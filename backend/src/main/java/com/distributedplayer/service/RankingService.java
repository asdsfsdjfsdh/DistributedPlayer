package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.distributedplayer.model.entity.Ranking;
import com.distributedplayer.model.entity.RankingItem;
import com.distributedplayer.repository.RankingItemMapper;
import com.distributedplayer.repository.RankingMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.*;

@Service
public class RankingService {

    private static final Logger log = LoggerFactory.getLogger(RankingService.class);

    private final RankingMapper rankingMapper;
    private final RankingItemMapper rankingItemMapper;
    private final javax.sql.DataSource dataSource;

    public RankingService(RankingMapper rankingMapper,
                          RankingItemMapper rankingItemMapper,
                          javax.sql.DataSource dataSource) {
        this.rankingMapper = rankingMapper;
        this.rankingItemMapper = rankingItemMapper;
        this.dataSource = dataSource;
    }

    public List<Ranking> getRankings() {
        return rankingMapper.selectList(
                new LambdaQueryWrapper<Ranking>()
                        .eq(Ranking::getStatus, 0)
                        .orderByAsc(Ranking::getSortOrder));
    }

    public List<Map<String, Object>> getItems(Long rankingId, int size) {
        List<Map<String, Object>> items = rankingMapper.selectItemsWithSong(rankingId, size);
        List<Map<String, Object>> result = new ArrayList<>();
        for (Map<String, Object> item : items) {
            Map<String, Object> map = new LinkedHashMap<>();
            map.put("rank", item.get("rank_position"));
            map.put("songId", item.get("song_id"));
            map.put("title", item.get("title"));
            map.put("artist", item.get("artist"));
            map.put("coverUrl", item.get("cover_url"));
            map.put("tag", item.get("tag") != null ? item.get("tag") : "");
            map.put("rankChange", item.get("rank_change") != null ? item.get("rank_change") : 0);
            result.add(map);
        }
        return result;
    }

    /**
     * 根据榜单类型重建排名，SQL 由内部生成。
     */
    public void rebuildRanking(String typeKey) {
        String sql;
        switch (typeKey) {
            case "hot":
                sql = "SELECT s.id FROM t_song s " +
                      "LEFT JOIN t_play_history h ON h.song_id = s.id AND h.played_at > DATE_SUB(NOW(), INTERVAL 7 DAY) " +
                      "WHERE s.status = 0 GROUP BY s.id ORDER BY COUNT(h.id) DESC LIMIT 20";
                break;
            case "new":
                sql = "SELECT s.id FROM t_song s " +
                      "LEFT JOIN t_play_history h ON h.song_id = s.id AND h.played_at > DATE_SUB(NOW(), INTERVAL 7 DAY) " +
                      "WHERE s.status = 0 AND s.created_at > DATE_SUB(NOW(), INTERVAL 7 DAY) " +
                      "GROUP BY s.id ORDER BY COUNT(h.id) DESC, s.created_at DESC LIMIT 20";
                break;
            case "rising":
                sql = "SELECT s.id FROM t_song s " +
                      "LEFT JOIN t_play_history h ON h.song_id = s.id AND h.played_at > DATE_SUB(NOW(), INTERVAL 24 HOUR) " +
                      "WHERE s.status = 0 GROUP BY s.id ORDER BY COUNT(h.id) DESC LIMIT 20";
                break;
            default:
                log.warn("unknown ranking typeKey: {}", typeKey);
                return;
        }
        rebuildRankingInternal(typeKey, sql);
    }

    private void rebuildRankingInternal(String typeKey, String countSql) {
        Ranking ranking = rankingMapper.selectOne(
                new LambdaQueryWrapper<Ranking>()
                        .eq(Ranking::getTypeKey, typeKey));
        if (ranking == null) {
            log.warn("ranking typeKey not found: {}", typeKey);
            return;
        }

        try (var conn = dataSource.getConnection();
             var stmt = conn.createStatement()) {

            var rs = stmt.executeQuery(countSql);
            List<Long> songIds = new ArrayList<>();
            while (rs.next()) {
                songIds.add(rs.getLong(1));
            }

            // 读取旧排名用于 rank_change 计算
            Map<Long, Integer> oldRanks = new HashMap<>();
            var oldItems = rankingItemMapper.selectList(
                    new LambdaQueryWrapper<RankingItem>()
                            .eq(RankingItem::getRankingId, ranking.getId()));
            for (RankingItem item : oldItems) {
                oldRanks.put(item.getSongId(), item.getRankPosition());
            }

            // 清空旧数据
            rankingItemMapper.delete(
                    new LambdaQueryWrapper<RankingItem>()
                            .eq(RankingItem::getRankingId, ranking.getId()));

            // 写入新排名
            for (int i = 0; i < songIds.size() && i < 20; i++) {
                Long songId = songIds.get(i);
                int newRank = i + 1;
                Integer oldRank = oldRanks.get(songId);
                int rankChange = oldRank != null ? oldRank - newRank : 0;

                String tag = computeTag(typeKey, newRank, rankChange);

                RankingItem item = new RankingItem();
                item.setRankingId(ranking.getId());
                item.setSongId(songId);
                item.setRankPosition(newRank);
                item.setTag(tag);
                item.setScore(BigDecimal.ZERO);
                item.setRankChange(rankChange);
                rankingItemMapper.insert(item);
            }

            log.info("ranking {} rebuilt, {} songs updated", typeKey, Math.min(songIds.size(), 20));
        } catch (Exception e) {
            log.error("rebuild ranking {} failed", typeKey, e);
        }
    }

    private String computeTag(String typeKey, int rank, int rankChange) {
        if ("rising".equals(typeKey)) {
            if (rankChange >= 10) return "爆";
            if (rankChange >= 5) return "热";
        }
        if (rankChange >= 10) return "爆";
        if (rankChange >= 5) return "热";
        if (rank <= 3) return "热";
        return "";
    }
}
