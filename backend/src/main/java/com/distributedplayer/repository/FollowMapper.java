package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.Follow;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface FollowMapper extends BaseMapper<Follow> {

    @Select("SELECT COUNT(*) FROM t_follow WHERE follower_id = #{userId}")
    int countFollowing(@Param("userId") Long userId);

    @Select("SELECT COUNT(*) FROM t_follow WHERE followee_id = #{userId}")
    int countFollowers(@Param("userId") Long userId);

    @Select("SELECT COUNT(*) > 0 FROM t_follow WHERE follower_id = #{userId} AND followee_id = #{targetId}")
    boolean isFollowing(@Param("userId") Long userId, @Param("targetId") Long targetId);

    @Select("SELECT u.id AS userId, u.nickname, u.avatar_url AS avatarUrl, " +
            "f.created_at AS followedAt " +
            "FROM t_follow f JOIN t_user u ON u.id = f.followee_id AND u.status = 0 " +
            "WHERE f.follower_id = #{userId} ORDER BY f.created_at DESC")
    List<Map<String, Object>> selectFollowing(@Param("userId") Long userId);

    @Select("SELECT u.id AS userId, u.nickname, u.avatar_url AS avatarUrl, " +
            "f.created_at AS followedAt, " +
            "(SELECT COUNT(*) > 0 FROM t_follow f2 WHERE f2.follower_id = #{userId} AND f2.followee_id = u.id) AS isFollowing " +
            "FROM t_follow f JOIN t_user u ON u.id = f.follower_id AND u.status = 0 " +
            "WHERE f.followee_id = #{userId} ORDER BY f.created_at DESC")
    List<Map<String, Object>> selectFollowers(@Param("userId") Long userId);
}
