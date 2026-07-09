package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.model.dto.CreateCommentRequest;
import com.distributedplayer.model.vo.CommentVO;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.CommentService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@Tag(name = "评论模块", description = "歌单/单曲评论：发表、列表、删除")
@RestController
@RequestMapping("/api/comments")
public class CommentController {

    private final CommentService commentService;

    public CommentController(CommentService commentService) {
        this.commentService = commentService;
    }

    @Operation(summary = "评论列表（公开，登录时返回 isMine）")
    @GetMapping
    public Result<Map<String, Object>> list(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestParam Integer targetType,
            @RequestParam Long targetId,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        Long currentUserId = userDetails != null ? userDetails.getUserId() : null;
        return Result.success(commentService.list(targetType, targetId, page, size, currentUserId));
    }

    @Operation(summary = "发表评论")
    @PostMapping
    public Result<CommentVO> add(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestBody CreateCommentRequest request) {
        CommentVO vo = commentService.add(userDetails.getUserId(),
                request.getTargetType(), request.getTargetId(), request.getContent());
        return Result.success(vo);
    }

    @Operation(summary = "删除评论（仅本人）")
    @DeleteMapping("/{id}")
    public Result<Void> delete(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id) {
        commentService.delete(userDetails.getUserId(), id);
        return Result.success();
    }
}
