package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.PlaylistFavorite;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface PlaylistFavoriteMapper extends BaseMapper<PlaylistFavorite> {

    /** 关注数：用户收藏了多少歌单 */
    @Select("SELECT COUNT(*) FROM t_playlist_favorite WHERE user_id = #{userId}")
    int countFollowing(@Param("userId") Long userId);

    /** 粉丝数：有多少人收藏了该用户的歌单 */
    @Select("SELECT COUNT(DISTINCT pf.user_id) FROM t_playlist p " +
            "JOIN t_playlist_favorite pf ON pf.playlist_id = p.id " +
            "WHERE p.user_id = #{userId} AND p.status = 0 AND pf.user_id != #{userId}")
    int countFollowers(@Param("userId") Long userId);
}
