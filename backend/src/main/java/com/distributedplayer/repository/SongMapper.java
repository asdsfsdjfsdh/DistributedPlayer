package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.Song;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface SongMapper extends BaseMapper<Song> {

    @Select("SELECT artist, COUNT(*) AS songCount, MAX(cover_url) AS coverUrl " +
            "FROM t_song WHERE status = 0 AND artist LIKE CONCAT('%', #{keyword}, '%') " +
            "GROUP BY artist ORDER BY songCount DESC " +
            "LIMIT #{offset}, #{size}")
    List<Map<String, Object>> searchArtists(@Param("keyword") String keyword,
                                            @Param("offset") int offset,
                                            @Param("size") int size);

    @Select("SELECT COUNT(DISTINCT artist) FROM t_song " +
            "WHERE status = 0 AND artist LIKE CONCAT('%', #{keyword}, '%')")
    int countArtists(@Param("keyword") String keyword);
}
