package com.distributedplayer.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.PlayHistory;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.repository.PlayHistoryMapper;
import com.distributedplayer.repository.SongMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Service
public class HistoryService {

    private static final Logger log = LoggerFactory.getLogger(HistoryService.class);

    private final PlayHistoryMapper historyMapper;
    private final SongMapper songMapper;

    public HistoryService(PlayHistoryMapper historyMapper, SongMapper songMapper) {
        this.historyMapper = historyMapper;
        this.songMapper = songMapper;
    }

    /**
     * 分页查询用户播放历史（按歌曲去重，保留每首最近一次，按播放时间倒序）
     */
    public Page<Map<String, Object>> listByUser(Long userId, int page, int size) {
        int offset = (page - 1) * size;
        List<Map<String, Object>> rows = historyMapper.recentDistinctSongs(userId, offset, size);
        long total = historyMapper.countDistinctSongs(userId);

        List<Long> songIds = rows.stream()
                .map(r -> ((Number) r.get("songId")).longValue())
                .collect(Collectors.toList());

        Map<Long, Song> songMap = new HashMap<>();
        if (!songIds.isEmpty()) {
            songMapper.selectBatchIds(songIds).forEach(s -> songMap.put(s.getId(), s));
        }

        List<Map<String, Object>> records = new ArrayList<>();
        for (Map<String, Object> row : rows) {
            Long sid = ((Number) row.get("songId")).longValue();
            Song song = songMap.get(sid);
            if (song == null) {
                continue;
            }
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", sid);
            item.put("progress", 0);
            item.put("playedAt", row.get("playedAt"));
            item.put("song", song);
            records.add(item);
        }

        Page<Map<String, Object>> response = new Page<>(page, size);
        response.setTotal(total);
        response.setRecords(records);
        return response;
    }

    /**
     * 记录播放
     */
    public void record(Long userId, Long songId, int progress) {
        PlayHistory history = new PlayHistory();
        history.setUserId(userId);
        history.setSongId(songId);
        history.setProgress(progress);
        historyMapper.insert(history);
    }
}
