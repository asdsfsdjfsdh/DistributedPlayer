package com.distributedplayer.model.dto;

import jakarta.validation.constraints.NotBlank;

/**
 * 登录请求 — 支持邮箱或用户名登录
 */
public class LoginRequest {

    @NotBlank(message = "账号不能为空")
    private String account;

    @NotBlank(message = "密码不能为空")
    private String password;

    public String getAccount() { return account; }
    public void setAccount(String account) { this.account = account; }

    public String getPassword() { return password; }
    public void setPassword(String password) { this.password = password; }
}
