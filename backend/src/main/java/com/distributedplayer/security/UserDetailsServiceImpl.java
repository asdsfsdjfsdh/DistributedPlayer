package com.distributedplayer.security;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.distributedplayer.model.entity.User;
import com.distributedplayer.repository.UserMapper;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;

/**
 * 用户信息加载服务
 */
@Service
public class UserDetailsServiceImpl implements UserDetailsService {

    private final UserMapper userMapper;

    public UserDetailsServiceImpl(UserMapper userMapper) {
        this.userMapper = userMapper;
    }

    @Override
    public UserDetails loadUserByUsername(String email) throws UsernameNotFoundException {
        User user = userMapper.selectOne(
                new LambdaQueryWrapper<User>().eq(User::getEmail, email)
        );
        if (user == null) {
            throw new UsernameNotFoundException("用户不存在: " + email);
        }
        if (user.getStatus() != 0) {
            throw new UsernameNotFoundException("账号已被封禁: " + email);
        }
        return new UserDetailsImpl(user);
    }
}
