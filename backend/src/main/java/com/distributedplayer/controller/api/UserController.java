package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.model.entity.User;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.UserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 用户资料接口控制器
 */
@Tag(name = "用户模块", description = "获取/更新用户资料")
@RestController
@RequestMapping("/api/user")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @Operation(summary = "获取当前用户资料（含统计）")
    @GetMapping("/profile")
    public Result<Map<String, Object>> getProfile(@AuthenticationPrincipal UserDetailsImpl userDetails) {
        User user = userService.getUserById(userDetails.getUserId());
        if (user == null) {
            return Result.error(404, "用户不存在");
        }

        Map<String, Object> stats = userService.getProfileStats(user.getId());

        Map<String, Object> profile = new java.util.LinkedHashMap<>();
        profile.put("id", user.getId());
        profile.put("nickname", user.getNickname() != null ? user.getNickname() : "");
        profile.put("email", user.getEmail() != null ? user.getEmail() : "");
        profile.put("avatarUrl", user.getAvatarUrl() != null ? user.getAvatarUrl() : "");
        profile.put("authType", user.getAuthType() != null ? user.getAuthType() : 1);
        profile.put("theme", user.getTheme() != null ? user.getTheme() : 0);
        profile.put("listenHours", stats.get("listenHours"));
        profile.put("level", stats.get("level"));
        profile.put("following", stats.get("following"));
        profile.put("followers", stats.get("followers"));
        profile.put("playlistCount", stats.get("playlistCount"));
        profile.put("hoursToNextLevel", userService.hoursToNextLevel(
                ((Number) stats.get("listenHours")).doubleValue()));
        return Result.success(profile);
    }

    @Operation(summary = "更新当前用户资料")
    @PutMapping("/profile")
    public Result<Void> updateProfile(@AuthenticationPrincipal UserDetailsImpl userDetails,
                                       @RequestBody Map<String, Object> body) {
        User user = userService.getUserById(userDetails.getUserId());
        if (user == null) {
            return Result.error(404, "用户不存在");
        }

        if (body.containsKey("nickname")) {
            user.setNickname((String) body.get("nickname"));
        }
        if (body.containsKey("avatarUrl")) {
            user.setAvatarUrl((String) body.get("avatarUrl"));
        }
        if (body.containsKey("theme")) {
            user.setTheme((Integer) body.get("theme"));
        }

        userService.updateProfile(user);
        return Result.success();
    }
}
