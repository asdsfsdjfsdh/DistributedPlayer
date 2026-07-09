package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.entity.*;
import com.distributedplayer.repository.*;
import com.distributedplayer.security.JwtTokenProvider;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.Map;

@Service
public class AdminService {

    private static final Logger log = LoggerFactory.getLogger(AdminService.class);

    private final AdminMapper adminMapper;
    private final UserMapper userMapper;
    private final SongMapper songMapper;
    private final PlaylistMapper playlistMapper;
    private final PlaylistSongMapper playlistSongMapper;
    private final FavoriteMapper favoriteMapper;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider jwtTokenProvider;

    public AdminService(AdminMapper adminMapper, UserMapper userMapper,
                        SongMapper songMapper, PlaylistMapper playlistMapper,
                        PlaylistSongMapper playlistSongMapper,
                        FavoriteMapper favoriteMapper,
                        PasswordEncoder passwordEncoder,
                        JwtTokenProvider jwtTokenProvider) {
        this.adminMapper = adminMapper;
        this.userMapper = userMapper;
        this.songMapper = songMapper;
        this.playlistMapper = playlistMapper;
        this.playlistSongMapper = playlistSongMapper;
        this.favoriteMapper = favoriteMapper;
        this.passwordEncoder = passwordEncoder;
        this.jwtTokenProvider = jwtTokenProvider;
    }

    /**
     * 管理员登录：验证用户名密码，返回 JWT
     */
    public String authenticate(String username, String password) {
        Admin admin = adminMapper.selectOne(
                new LambdaQueryWrapper<Admin>().eq(Admin::getUsername, username));
        if (admin == null) {
            throw new RuntimeException(ResultCode.ADMIN_NOT_FOUND.getMessage());
        }
        if (!passwordEncoder.matches(password, admin.getPassword())) {
            throw new RuntimeException(ResultCode.ADMIN_PASSWORD_ERROR.getMessage());
        }
        log.info("管理员登录成功: username={}", username);
        return jwtTokenProvider.generateAdminToken(admin.getId(), admin.getUsername());
    }

    /**
     * 仪表盘统计数据
     */
    public Map<String, Object> getDashboardStats() {
        Map<String, Object> stats = new LinkedHashMap<>();
        stats.put("userCount", userMapper.selectCount(null));
        stats.put("songCount", songMapper.selectCount(null));
        stats.put("playlistCount", playlistMapper.selectCount(null));

        // 今日新增用户
        Long todayUsers = userMapper.selectCount(
                new LambdaQueryWrapper<User>()
                        .ge(User::getCreatedAt, LocalDate.now().atStartOfDay()));
        stats.put("todayUsers", todayUsers);
        return stats;
    }

    /**
     * 分页查询所有用户（按注册时间倒序）
     */
    public Page<User> listUsers(int page, int size, String keyword) {
        Page<User> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<User> wrapper = new LambdaQueryWrapper<>();
        if (keyword != null && !keyword.isBlank()) {
            wrapper.and(w -> w.like(User::getNickname, keyword)
                    .or().like(User::getEmail, keyword));
        }
        wrapper.orderByDesc(User::getCreatedAt);
        return userMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 封禁/解封用户
     */
    public void updateUserStatus(Long userId, Integer status) {
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new RuntimeException("用户不存在");
        }
        user.setStatus(status);
        userMapper.updateById(user);
    }

    /**
     * 分页查询所有歌曲（含已下架）
     */
    public Page<Song> listSongs(int page, int size, String keyword) {
        Page<Song> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<Song> wrapper = new LambdaQueryWrapper<>();
        if (keyword != null && !keyword.isBlank()) {
            wrapper.and(w -> w.like(Song::getTitle, keyword)
                    .or().like(Song::getArtist, keyword)
                    .or().like(Song::getAlbum, keyword));
        }
        wrapper.orderByDesc(Song::getCreatedAt);
        return songMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 新增歌曲
     */
    public Song createSong(Song song) {
        song.setStatus(0);
        songMapper.insert(song);
        return song;
    }

    /**
     * 编辑歌曲
     */
    public void updateSong(Song song) {
        songMapper.updateById(song);
    }

    /**
     * 删除歌曲（硬删除 + 清理关联数据）
     */
    public void deleteSong(Long songId) {
        Song song = songMapper.selectById(songId);
        if (song == null) {
            throw new RuntimeException("歌曲不存在");
        }
        // 删除歌单关联
        playlistSongMapper.delete(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getSongId, songId));
        // 删除收藏
        favoriteMapper.delete(
                new LambdaQueryWrapper<Favorite>()
                        .eq(Favorite::getSongId, songId));
        songMapper.deleteById(songId);
    }

    /**
     * 分页查询所有歌单（含已下架）
     */
    public Page<Playlist> listPlaylists(int page, int size, String keyword) {
        Page<Playlist> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<Playlist> wrapper = new LambdaQueryWrapper<>();
        if (keyword != null && !keyword.isBlank()) {
            wrapper.like(Playlist::getName, keyword);
        }
        wrapper.orderByDesc(Playlist::getUpdatedAt);
        return playlistMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 获取歌单歌曲数
     */
    public Long getPlaylistSongCount(Long playlistId) {
        return playlistSongMapper.selectCount(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getPlaylistId, playlistId));
    }

    /**
     * 上架/下架歌单
     */
    public void updatePlaylistStatus(Long playlistId, Integer status) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null) {
            throw new RuntimeException("歌单不存在");
        }
        playlist.setStatus(status);
        playlistMapper.updateById(playlist);
    }
}
