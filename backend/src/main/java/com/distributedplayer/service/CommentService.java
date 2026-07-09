package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.entity.Comment;
import com.distributedplayer.model.entity.User;
import com.distributedplayer.model.vo.CommentVO;
import com.distributedplayer.repository.CommentMapper;
import com.distributedplayer.repository.UserMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Service
public class CommentService {

    private static final Logger log = LoggerFactory.getLogger(CommentService.class);
    private static final int MAX_CONTENT_LEN = 500;

    private final CommentMapper commentMapper;
    private final UserMapper userMapper;

    public CommentService(CommentMapper commentMapper, UserMapper userMapper) {
        this.commentMapper = commentMapper;
        this.userMapper = userMapper;
    }

    /**
     * 分页查询评论（按时间倒序），拼装作者信息与 isMine
     */
    public Map<String, Object> list(Integer targetType, Long targetId, int page, int size, Long currentUserId) {
        Page<Comment> pageParam = new Page<>(page, size);
        Page<Comment> result = commentMapper.selectPage(pageParam,
                new LambdaQueryWrapper<Comment>()
                        .eq(Comment::getTargetType, targetType)
                        .eq(Comment::getTargetId, targetId)
                        .orderByDesc(Comment::getCreatedAt));

        List<Long> userIds = result.getRecords().stream()
                .map(Comment::getUserId).distinct().collect(Collectors.toList());

        Map<Long, User> userMap = new HashMap<>();
        if (!userIds.isEmpty()) {
            userMapper.selectBatchIds(userIds).forEach(u -> userMap.put(u.getId(), u));
        }

        List<CommentVO> vos = new ArrayList<>();
        for (Comment c : result.getRecords()) {
            User author = userMap.get(c.getUserId());
            String nickname = author != null && author.getNickname() != null ? author.getNickname() : "用户";
            String avatarUrl = author != null ? author.getAvatarUrl() : null;
            boolean mine = currentUserId != null && currentUserId.equals(c.getUserId());
            vos.add(new CommentVO(c.getId(), c.getUserId(), nickname, avatarUrl,
                    c.getContent(), c.getCreatedAt(), mine));
        }

        Map<String, Object> map = new LinkedHashMap<>();
        map.put("records", vos);
        map.put("total", result.getTotal());
        map.put("current", result.getCurrent());
        map.put("pages", result.getPages());
        return map;
    }

    /**
     * 发表评论
     */
    public CommentVO add(Long userId, Integer targetType, Long targetId, String content) {
        if (content == null || content.trim().isEmpty()) {
            throw new RuntimeException("评论内容不能为空");
        }
        String trimmed = content.trim();
        if (trimmed.length() > MAX_CONTENT_LEN) {
            trimmed = trimmed.substring(0, MAX_CONTENT_LEN);
        }

        Comment comment = new Comment();
        comment.setTargetType(targetType);
        comment.setTargetId(targetId);
        comment.setUserId(userId);
        comment.setContent(trimmed);
        commentMapper.insert(comment);

        Comment saved = commentMapper.selectById(comment.getId());
        User author = userMapper.selectById(userId);
        String nickname = author != null && author.getNickname() != null ? author.getNickname() : "用户";
        String avatarUrl = author != null ? author.getAvatarUrl() : null;
        return new CommentVO(saved.getId(), userId, nickname, avatarUrl,
                saved.getContent(), saved.getCreatedAt(), true);
    }

    /**
     * 删除评论（仅作者本人）
     */
    public void delete(Long userId, Long commentId) {
        Comment comment = commentMapper.selectById(commentId);
        if (comment == null) {
            throw new RuntimeException(ResultCode.COMMENT_NOT_FOUND.getMessage());
        }
        if (!comment.getUserId().equals(userId)) {
            throw new RuntimeException(ResultCode.COMMENT_DENIED.getMessage());
        }
        commentMapper.deleteById(commentId);
    }
}
