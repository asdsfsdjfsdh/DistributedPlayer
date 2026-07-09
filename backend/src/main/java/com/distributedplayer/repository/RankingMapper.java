package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.Ranking;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface RankingMapper extends BaseMapper<Ranking> {

    @Select("SELECT ri.rank_position, ri.song_id, ri.tag, ri.rank_change, " +
            "s.title, s.artist, s.cover_url " +
            "FROM t_ranking_item ri " +
            "JOIN t_song s ON s.id = ri.song_id AND s.status = 0 " +
            "WHERE ri.ranking_id = #{rankingId} " +
            "ORDER BY ri.rank_position ASC " +
            "LIMIT #{size}")
    List<Map<String, Object>> selectItemsWithSong(@Param("rankingId") Long rankingId, @Param("size") int size);
}
