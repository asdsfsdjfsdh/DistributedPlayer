package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.distributedplayer.model.entity.Follow;
import com.distributedplayer.repository.FollowMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.*;

@Service
public class FollowService {

    private static final Logger log = LoggerFactory.getLogger(FollowService.class);
    private final FollowMapper followMapper;

    public FollowService(FollowMapper followMapper) {
        this.followMapper = followMapper;
    }

    public boolean follow(Long userId, Long targetId) {
        if (userId.equals(targetId)) return false;
        Follow existing = followMapper.selectOne(
                new LambdaQueryWrapper<Follow>()
                        .eq(Follow::getFollowerId, userId)
                        .eq(Follow::getFolloweeId, targetId));
        if (existing != null) return true;
        Follow f = new Follow();
        f.setFollowerId(userId);
        f.setFolloweeId(targetId);
        return followMapper.insert(f) > 0;
    }

    public boolean unfollow(Long userId, Long targetId) {
        return followMapper.delete(
                new LambdaQueryWrapper<Follow>()
                        .eq(Follow::getFollowerId, userId)
                        .eq(Follow::getFolloweeId, targetId)) > 0;
    }

    public List<Map<String, Object>> getFollowing(Long userId) {
        return followMapper.selectFollowing(userId);
    }

    public List<Map<String, Object>> getFollowers(Long userId) {
        List<Map<String, Object>> rows = followMapper.selectFollowers(userId);
        for (Map<String, Object> row : rows) {
            row.compute("isFollowing", (k, isFollowing) -> isFollowing != null && ((Number) isFollowing).intValue() > 0);
        }
        return rows;
    }

    public int countFollowing(Long userId) {
        return followMapper.countFollowing(userId);
    }

    public int countFollowers(Long userId) {
        return followMapper.countFollowers(userId);
    }

    public boolean isFollowing(Long userId, Long targetId) {
        return followMapper.isFollowing(userId, targetId);
    }
}
