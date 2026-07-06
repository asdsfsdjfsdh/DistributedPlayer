package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Playlist;
import com.distributedplayer.model.entity.PlaylistSong;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.repository.PlaylistMapper;
import com.distributedplayer.repository.PlaylistSongMapper;
import com.distributedplayer.repository.SongMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.*;

@Service
public class PlaylistService {

    private static final Logger log = LoggerFactory.getLogger(PlaylistService.class);

    private final PlaylistMapper playlistMapper;
    private final PlaylistSongMapper playlistSongMapper;
    private final SongMapper songMapper;

    public PlaylistService(PlaylistMapper playlistMapper, PlaylistSongMapper playlistSongMapper, SongMapper songMapper) {
        this.playlistMapper = playlistMapper;
        this.playlistSongMapper = playlistSongMapper;
        this.songMapper = songMapper;
    }

    /**
     * 分页查询歌单。type=0 私人（按userId），type=1 公共，type=null 全部
     */
    public Page<Playlist> list(Long userId, Integer type, int page, int size) {
        Page<Playlist> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<Playlist> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(Playlist::getStatus, 0);
        if (type != null) {
            wrapper.eq(Playlist::getType, type);
        }
        if (type == null || type == 0) {
            wrapper.eq(Playlist::getUserId, userId);
        }
        wrapper.orderByDesc(Playlist::getUpdatedAt);
        return playlistMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 公开歌单列表（无需认证，type=1）
     */
    public Page<Playlist> listPublic(int page, int size) {
        Page<Playlist> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<Playlist> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(Playlist::getStatus, 0)
               .eq(Playlist::getType, 1)
               .orderByDesc(Playlist::getUpdatedAt);
        return playlistMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 歌单详情（含歌曲列表）
     */
    public Map<String, Object> getDetail(Long playlistId) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null || playlist.getStatus() == 1) {
            return null;
        }

        List<PlaylistSong> links = playlistSongMapper.selectList(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getPlaylistId, playlistId)
                        .orderByAsc(PlaylistSong::getSortOrder));

        List<Song> songs = new ArrayList<>();
        for (PlaylistSong link : links) {
            Song song = songMapper.selectById(link.getSongId());
            if (song != null && song.getStatus() == 0) {
                songs.add(song);
            }
        }

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("id", playlist.getId());
        result.put("name", playlist.getName());
        result.put("coverUrl", playlist.getCoverUrl());
        result.put("description", playlist.getDescription());
        result.put("userId", playlist.getUserId());
        result.put("type", playlist.getType());
        result.put("createdAt", playlist.getCreatedAt());
        result.put("songs", songs);
        return result;
    }

    /**
     * 创建私人歌单
     */
    public Playlist create(Long userId, String name, String description, String coverUrl) {
        Playlist playlist = new Playlist();
        playlist.setUserId(userId);
        playlist.setName(name);
        playlist.setDescription(description);
        playlist.setCoverUrl(coverUrl);
        playlist.setStatus(0);
        playlist.setType(0);
        playlistMapper.insert(playlist);
        return playlist;
    }

    /**
     * 更新歌单：私人歌单仅创建者可改，公共歌单禁止用户修改
     */
    public boolean update(Long playlistId, Long userId, String name, String description, String coverUrl) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null || playlist.getStatus() == 1) {
            return false;
        }
        if (isPublicPlaylist(playlist)) {
            return false;
        }
        if (!playlist.getUserId().equals(userId)) {
            return false;
        }
        if (name != null) playlist.setName(name);
        if (description != null) playlist.setDescription(description);
        if (coverUrl != null) playlist.setCoverUrl(coverUrl);
        playlistMapper.updateById(playlist);
        return true;
    }

    /**
     * 删除歌单：私人歌单仅创建者可删，公共歌单禁止用户删除
     */
    public boolean delete(Long playlistId, Long userId) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null || playlist.getStatus() == 1) {
            return false;
        }
        if (isPublicPlaylist(playlist)) {
            return false;
        }
        if (!playlist.getUserId().equals(userId)) {
            return false;
        }
        playlist.setStatus(1);
        playlistMapper.updateById(playlist);
        return true;
    }

    /**
     * 向歌单添加歌曲：私人歌单仅创建者可加，公共歌单禁止用户操作
     */
    public boolean addSong(Long playlistId, Long userId, Long songId, Integer sortOrder) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null || playlist.getStatus() == 1) {
            return false;
        }
        if (isPublicPlaylist(playlist)) {
            return false;
        }
        if (!playlist.getUserId().equals(userId)) {
            return false;
        }

        PlaylistSong existing = playlistSongMapper.selectOne(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getPlaylistId, playlistId)
                        .eq(PlaylistSong::getSongId, songId));
        if (existing != null) {
            return false;
        }

        PlaylistSong link = new PlaylistSong();
        link.setPlaylistId(playlistId);
        link.setSongId(songId);
        link.setSortOrder(sortOrder != null ? sortOrder : 0);
        playlistSongMapper.insert(link);
        return true;
    }

    /**
     * 从歌单移除歌曲：私人歌单仅创建者可删，公共歌单禁止用户操作
     */
    public boolean removeSong(Long playlistId, Long userId, Long songId) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null || playlist.getStatus() == 1) {
            return false;
        }
        if (isPublicPlaylist(playlist)) {
            return false;
        }
        if (!playlist.getUserId().equals(userId)) {
            return false;
        }

        int deleted = playlistSongMapper.delete(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getPlaylistId, playlistId)
                        .eq(PlaylistSong::getSongId, songId));
        return deleted > 0;
    }

    private boolean isPublicPlaylist(Playlist playlist) {
        return playlist.getType() != null && playlist.getType() == 1;
    }
}
