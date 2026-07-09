package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.FollowService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@Tag(name = "关注模块", description = "用户关注/取关、关注列表、粉丝列表")
@RestController
@RequestMapping("/api/user")
public class FollowController {

    private final FollowService followService;

    public FollowController(FollowService followService) {
        this.followService = followService;
    }

    @Operation(summary = "关注用户")
    @PostMapping("/follow/{userId}")
    public Result<Void> follow(@AuthenticationPrincipal UserDetailsImpl userDetails,
                                @PathVariable Long userId) {
        if (followService.follow(userDetails.getUserId(), userId)) {
            return Result.success();
        }
        return Result.error(400, "操作失败");
    }

    @Operation(summary = "取消关注")
    @DeleteMapping("/follow/{userId}")
    public Result<Void> unfollow(@AuthenticationPrincipal UserDetailsImpl userDetails,
                                  @PathVariable Long userId) {
        followService.unfollow(userDetails.getUserId(), userId);
        return Result.success();
    }

    @Operation(summary = "我的关注列表")
    @GetMapping("/following")
    public Result<List<Map<String, Object>>> following(
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        return Result.success(followService.getFollowing(userDetails.getUserId()));
    }

    @Operation(summary = "我的粉丝列表")
    @GetMapping("/followers")
    public Result<List<Map<String, Object>>> followers(
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        return Result.success(followService.getFollowers(userDetails.getUserId()));
    }
}
