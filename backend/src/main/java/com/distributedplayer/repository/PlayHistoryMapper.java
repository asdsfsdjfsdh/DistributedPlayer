package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.PlayHistory;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface PlayHistoryMapper extends BaseMapper<PlayHistory> {

    @Select("SELECT COALESCE(SUM(s.duration) / 3600.0, 0) FROM t_play_history h " +
            "JOIN t_song s ON s.id = h.song_id AND s.status = 0 " +
            "WHERE h.user_id = #{userId}")
    double totalListenHours(@Param("userId") Long userId);

    /**
     * 最近播放（按歌曲去重，保留每首最近一次），按最近播放时间倒序分页
     */
    @Select("SELECT h.song_id AS songId, MAX(h.played_at) AS playedAt " +
            "FROM t_play_history h " +
            "JOIN t_song s ON s.id = h.song_id AND s.status = 0 " +
            "WHERE h.user_id = #{userId} " +
            "GROUP BY h.song_id " +
            "ORDER BY playedAt DESC " +
            "LIMIT #{offset}, #{size}")
    List<Map<String, Object>> recentDistinctSongs(@Param("userId") Long userId,
                                                   @Param("offset") int offset,
                                                   @Param("size") int size);

    /**
     * 去重后的歌曲总数
     */
    @Select("SELECT COUNT(DISTINCT h.song_id) FROM t_play_history h " +
            "JOIN t_song s ON s.id = h.song_id AND s.status = 0 " +
            "WHERE h.user_id = #{userId}")
    long countDistinctSongs(@Param("userId") Long userId);
}
