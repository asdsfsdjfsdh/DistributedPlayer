package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.dto.LoginRequest;
import com.distributedplayer.model.dto.LoginResponse;
import com.distributedplayer.model.dto.RegisterRequest;
import com.distributedplayer.model.entity.User;
import com.distributedplayer.model.vo.UserSearchVO;
import com.distributedplayer.repository.FollowMapper;
import com.distributedplayer.repository.PlayHistoryMapper;
import com.distributedplayer.repository.UserMapper;
import com.distributedplayer.security.JwtTokenProvider;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.Map;

/**
 * 用户认证服务
 */
@Service
public class UserService {

    private static final Logger log = LoggerFactory.getLogger(UserService.class);

    private final UserMapper userMapper;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider jwtTokenProvider;
    private final PlaylistService playlistService;
    private final PlayHistoryMapper playHistoryMapper;
    private final FollowMapper followMapper;

    public UserService(UserMapper userMapper, PasswordEncoder passwordEncoder,
                       JwtTokenProvider jwtTokenProvider, PlaylistService playlistService,
                       PlayHistoryMapper playHistoryMapper, FollowMapper followMapper) {
        this.userMapper = userMapper;
        this.passwordEncoder = passwordEncoder;
        this.jwtTokenProvider = jwtTokenProvider;
        this.playlistService = playlistService;
        this.playHistoryMapper = playHistoryMapper;
        this.followMapper = followMapper;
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
        playlistService.createDefaultPlaylist(user.getId());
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
            playlistService.createDefaultPlaylist(user.getId());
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

    /**
     * 获取用户资料统计（听歌时长、关注、粉丝、歌单数）
     */
    public Map<String, Object> getProfileStats(Long userId) {
        double listenHours = playHistoryMapper.totalListenHours(userId);
        int following = followMapper.countFollowing(userId);
        int followers = followMapper.countFollowers(userId);
        var myPlaylists = playlistService.getUserPlaylists(userId);
        int playlistCount = myPlaylists != null ? myPlaylists.size() : 0;
        int level = calculateLevel(listenHours);

        Map<String, Object> stats = new java.util.LinkedHashMap<>();
        stats.put("listenHours", Math.round(listenHours * 10.0) / 10.0);
        stats.put("level", level);
        stats.put("following", following);
        stats.put("followers", followers);
        stats.put("playlistCount", playlistCount);
        return stats;
    }

    /**
     * 根据听歌总时长计算等级（阶梯增长）
     */
    public int calculateLevel(double totalHours) {
        int h = (int) totalHours;
        if (h < 10) return 1;
        if (h < 30) return 2;
        if (h < 60) return 3;
        if (h < 100) return 4;
        if (h < 200) return 5;
        if (h < 400) return 6;
        if (h < 800) return 7;
        if (h < 1500) return 8;
        if (h < 2500) return 9;
        if (h < 4000) return 10;
        if (h < 6000) return 11;
        if (h < 9000) return 12;
        if (h < 13000) return 13;
        return 14;
    }

    /**
     * 获取当前等级升级还需多少小时
     */
    public double hoursToNextLevel(double totalHours) {
        int currentLevel = calculateLevel(totalHours);
        double[] thresholds = { 10, 30, 60, 100, 200, 400, 800, 1500, 2500, 4000, 6000, 9000, 13000 };
        if (currentLevel >= 14) return 0;
        double next = thresholds[currentLevel - 1];
        return Math.max(0, next - totalHours);
    }

    /**
     * 搜索用户（按昵称模糊匹配）。currentUserId 为空表示匿名，isFollowing 统一为 false
     */
    public java.util.Map<String, Object> search(String keyword, int page, int size) {
        return search(keyword, page, size, null);
    }

    public java.util.Map<String, Object> search(String keyword, int page, int size, Long currentUserId) {
        com.baomidou.mybatisplus.extension.plugins.pagination.Page<User> pageParam =
                new com.baomidou.mybatisplus.extension.plugins.pagination.Page<>(page, size);
        LambdaQueryWrapper<User> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(User::getStatus, 0)
               .like(User::getNickname, keyword)
               .orderByDesc(User::getCreatedAt);
        com.baomidou.mybatisplus.extension.plugins.pagination.Page<User> userPage =
                userMapper.selectPage(pageParam, wrapper);

        java.util.List<UserSearchVO> vos = new java.util.ArrayList<>();
        for (User u : userPage.getRecords()) {
            boolean following = false;
            if (currentUserId != null && !currentUserId.equals(u.getId())) {
                following = followMapper.isFollowing(currentUserId, u.getId());
            }
            vos.add(new UserSearchVO(u.getId(), u.getNickname(), u.getAvatarUrl(), following));
        }

        java.util.Map<String, Object> result = new java.util.LinkedHashMap<>();
        result.put("records", vos);
        result.put("total", userPage.getTotal());
        result.put("current", userPage.getCurrent());
        result.put("pages", userPage.getPages());
        return result;
    }
}
