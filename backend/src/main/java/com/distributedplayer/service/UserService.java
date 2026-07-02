package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.dto.LoginRequest;
import com.distributedplayer.model.dto.LoginResponse;
import com.distributedplayer.model.dto.RegisterRequest;
import com.distributedplayer.model.entity.User;
import com.distributedplayer.repository.UserMapper;
import com.distributedplayer.security.JwtTokenProvider;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

/**
 * 用户认证服务
 */
@Service
public class UserService {

    private static final Logger log = LoggerFactory.getLogger(UserService.class);

    private final UserMapper userMapper;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider jwtTokenProvider;

    public UserService(UserMapper userMapper, PasswordEncoder passwordEncoder, JwtTokenProvider jwtTokenProvider) {
        this.userMapper = userMapper;
        this.passwordEncoder = passwordEncoder;
        this.jwtTokenProvider = jwtTokenProvider;
    }

    /**
     * 邮箱注册
     */
    public LoginResponse register(RegisterRequest request) {
        // 检查邮箱是否已注册
        User existingUser = userMapper.selectOne(
                new LambdaQueryWrapper<User>().eq(User::getEmail, request.getEmail())
        );
        if (existingUser != null) {
            throw new RuntimeException(ResultCode.EMAIL_ALREADY_REGISTERED.getMessage());
        }

        // 创建用户
        User user = new User();
        user.setEmail(request.getEmail());
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setNickname(request.getNickname());
        user.setAuthType(1);
        user.setTheme(0);
        user.setStatus(0);

        userMapper.insert(user);
        log.info("新用户注册成功: email={}, id={}", user.getEmail(), user.getId());

        // 生成Token
        String token = jwtTokenProvider.generateToken(user.getId(), user.getEmail());

        return new LoginResponse(token, user.getId(), user.getNickname(), user.getEmail(), user.getAvatarUrl());
    }

    /**
     * 邮箱或用户名登录
     */
    public LoginResponse login(LoginRequest request) {
        String account = request.getAccount();

        // 先按邮箱查询
        User user = userMapper.selectOne(
                new LambdaQueryWrapper<User>().eq(User::getEmail, account)
        );

        // 邮箱未匹配则按昵称查询
        if (user == null) {
            user = userMapper.selectOne(
                    new LambdaQueryWrapper<User>().eq(User::getNickname, account)
            );
        }

        if (user == null) {
            throw new RuntimeException(ResultCode.USER_NOT_FOUND.getMessage());
        }

        // 检查账号状态
        if (user.getStatus() != 0) {
            throw new RuntimeException(ResultCode.ACCOUNT_DISABLED.getMessage());
        }

        // 验证密码
        if (!passwordEncoder.matches(request.getPassword(), user.getPassword())) {
            throw new RuntimeException(ResultCode.PASSWORD_ERROR.getMessage());
        }

        // 生成Token
        String token = jwtTokenProvider.generateToken(user.getId(), user.getEmail());
        log.info("用户登录成功: account={}", account);

        return new LoginResponse(token, user.getId(), user.getNickname(), user.getEmail(), user.getAvatarUrl());
    }

    /**
     * 华为账号授权登录
     */
    public LoginResponse huaweiLogin(String openid) {
        // 查找已关联华为账号的用户
        User user = userMapper.selectOne(
                new LambdaQueryWrapper<User>().eq(User::getOpenid, openid)
        );

        if (user == null) {
            // 新用户：自动注册
            user = new User();
            user.setOpenid(openid);
            user.setAuthType(0);
            user.setNickname("华为用户");
            user.setTheme(0);
            user.setStatus(0);

            userMapper.insert(user);
            log.info("华为用户自动注册: openid={}, id={}", openid, user.getId());
        } else {
            // 检查账号状态
            if (user.getStatus() != 0) {
                throw new RuntimeException(ResultCode.ACCOUNT_DISABLED.getMessage());
            }
        }

        // 生成Token（华为用户的email可能为空）
        String email = user.getEmail() != null ? user.getEmail() : openid;
        String token = jwtTokenProvider.generateToken(user.getId(), email);
        log.info("华为用户登录成功: openid={}", openid);

        return new LoginResponse(token, user.getId(), user.getNickname(), email, user.getAvatarUrl());
    }

    /**
     * 根据ID查询用户
     */
    public User getUserById(Long userId) {
        return userMapper.selectById(userId);
    }

    /**
     * 更新用户资料
     */
    public void updateProfile(User user) {
        userMapper.updateById(user);
    }
}
