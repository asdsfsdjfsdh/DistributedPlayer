package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.PlayHistory;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface PlayHistoryMapper extends BaseMapper<PlayHistory> {

    @Select("SELECT COALESCE(SUM(s.duration) / 3600.0, 0) FROM t_play_history h " +
            "JOIN t_song s ON s.id = h.song_id AND s.status = 0 " +
            "WHERE h.user_id = #{userId}")
    double totalListenHours(@Param("userId") Long userId);
}
