package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.model.dto.LoginRequest;
import com.distributedplayer.model.dto.LoginResponse;
import com.distributedplayer.model.dto.RegisterRequest;
import com.distributedplayer.service.UserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 认证接口控制器
 */
@Tag(name = "认证模块", description = "用户注册、登录、华为授权")
@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final UserService userService;

    public AuthController(UserService userService) {
        this.userService = userService;
    }

    @Operation(summary = "邮箱注册")
    @PostMapping("/register")
    public Result<LoginResponse> register(@Valid @RequestBody RegisterRequest request) {
        LoginResponse response = userService.register(request);
        return Result.success(response);
    }

    @Operation(summary = "邮箱登录")
    @PostMapping("/login")
    public Result<LoginResponse> login(@Valid @RequestBody LoginRequest request) {
        LoginResponse response = userService.login(request);
        return Result.success(response);
    }

    @Operation(summary = "华为账号授权登录")
    @PostMapping("/huawei")
    public Result<LoginResponse> huaweiLogin(@RequestBody Map<String, String> body) {
        String openid = body.get("openid");
        if (openid == null || openid.isBlank()) {
            return Result.error(400, "openid 不能为空");
        }
        LoginResponse response = userService.huaweiLogin(openid);
        return Result.success(response);
    }
}
