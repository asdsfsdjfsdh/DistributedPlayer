package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.Playlist;
import com.distributedplayer.model.vo.PublicPlaylistItemVO;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface PlaylistMapper extends BaseMapper<Playlist> {

    /** 官方歌单列表（含歌曲数） */
    @Select("SELECT t_playlist.id, t_playlist.name, t_playlist.cover_url, t_playlist.description, " +
            "COUNT(ps.song_id) AS song_count " +
            "FROM t_playlist " +
            "LEFT JOIN t_playlist_song ps ON ps.playlist_id = t_playlist.id " +
            "WHERE t_playlist.status = 0 AND t_playlist.type = 1 " +
            "GROUP BY t_playlist.id " +
            "ORDER BY t_playlist.updated_at DESC " +
            "LIMIT #{size}")
    List<Map<String, Object>> selectPublicPlaylistsWithCount(@Param("size") int size);

    /** 我的歌单（type=0 默认 + type=2 自建），含歌曲数，封面为空时取第一首歌封面 */
    @Select("SELECT t_playlist.id, t_playlist.name, " +
            "COALESCE(t_playlist.cover_url, " +
            "  (SELECT s.cover_url FROM t_playlist_song ps2 " +
            "   JOIN t_song s ON s.id = ps2.song_id AND s.status = 0 " +
            "   WHERE ps2.playlist_id = t_playlist.id " +
            "   ORDER BY ps2.sort_order ASC LIMIT 1) " +
            ") AS cover_url, " +
            "t_playlist.description, t_playlist.type, COUNT(ps.song_id) AS song_count " +
            "FROM t_playlist " +
            "LEFT JOIN t_playlist_song ps ON ps.playlist_id = t_playlist.id " +
            "WHERE t_playlist.status = 0 AND t_playlist.user_id = #{userId} " +
            "AND t_playlist.type IN (0, 2) " +
            "GROUP BY t_playlist.id " +
            "ORDER BY t_playlist.type ASC, t_playlist.updated_at DESC")
    List<Map<String, Object>> selectUserPlaylists(@Param("userId") Long userId);

    /** 收藏的歌单（根据 playlist_id 列表），含歌曲数，封面为空时取第一首歌封面 */
    @Select("<script>" +
            "SELECT t_playlist.id, t_playlist.name, " +
            "COALESCE(t_playlist.cover_url, " +
            "  (SELECT s.cover_url FROM t_playlist_song ps2 " +
            "   JOIN t_song s ON s.id = ps2.song_id AND s.status = 0 " +
            "   WHERE ps2.playlist_id = t_playlist.id " +
            "   ORDER BY ps2.sort_order ASC LIMIT 1) " +
            ") AS cover_url, " +
            "t_playlist.description, t_playlist.type, COUNT(ps.song_id) AS song_count " +
            "FROM t_playlist " +
            "LEFT JOIN t_playlist_song ps ON ps.playlist_id = t_playlist.id " +
            "WHERE t_playlist.id IN " +
            "<foreach collection='ids' item='id' open='(' separator=',' close=')'>#{id}</foreach> " +
            "AND t_playlist.status = 0 " +
            "GROUP BY t_playlist.id " +
            "ORDER BY t_playlist.updated_at DESC" +
            "</script>")
    List<Map<String, Object>> selectFavoritePlaylists(@Param("ids") List<Long> ids);
}
