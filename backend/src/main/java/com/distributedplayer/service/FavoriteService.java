package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Favorite;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.repository.FavoriteMapper;
import com.distributedplayer.repository.SongMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Service
public class FavoriteService {

    private static final Logger log = LoggerFactory.getLogger(FavoriteService.class);

    private final FavoriteMapper favoriteMapper;
    private final SongMapper songMapper;
    private final PlaylistService playlistService;

    public FavoriteService(FavoriteMapper favoriteMapper, SongMapper songMapper,
                           PlaylistService playlistService) {
        this.favoriteMapper = favoriteMapper;
        this.songMapper = songMapper;
        this.playlistService = playlistService;
    }

    /**
     * 分页查询用户收藏的歌曲
     */
    public Page<Song> listByUser(Long userId, int page, int size) {
        Page<Favorite> favPage = new Page<>(page, size);
        Page<Favorite> result = favoriteMapper.selectPage(favPage,
                new LambdaQueryWrapper<Favorite>()
                        .eq(Favorite::getUserId, userId)
                        .orderByDesc(Favorite::getCreatedAt));

        List<Long> songIds = result.getRecords().stream()
                .map(Favorite::getSongId).collect(Collectors.toList());

        Page<Song> songPage = new Page<>(page, size);
        songPage.setTotal(result.getTotal());
        if (!songIds.isEmpty()) {
            List<Song> songs = songMapper.selectBatchIds(songIds);
            Map<Long, Song> songMap = songs.stream().collect(Collectors.toMap(Song::getId, s -> s));
            List<Song> ordered = songIds.stream().map(songMap::get).filter(Objects::nonNull).collect(Collectors.toList());
            songPage.setRecords(ordered);
        }
        return songPage;
    }

    /**
     * 添加收藏（幂等：已存在则忽略）
     */
    public void add(Long userId, Long songId) {
        Favorite existing = favoriteMapper.selectOne(
                new LambdaQueryWrapper<Favorite>()
                        .eq(Favorite::getUserId, userId)
                        .eq(Favorite::getSongId, songId));
        if (existing != null) {
            return;
        }
        Favorite favorite = new Favorite();
        favorite.setUserId(userId);
        favorite.setSongId(songId);
        favoriteMapper.insert(favorite);
        playlistService.addSongToDefaultPlaylist(userId, songId);
    }

    /**
     * 取消收藏
     */
    public boolean remove(Long userId, Long songId) {
        int deleted = favoriteMapper.delete(
                new LambdaQueryWrapper<Favorite>()
                        .eq(Favorite::getUserId, userId)
                        .eq(Favorite::getSongId, songId));
        if (deleted > 0) {
            playlistService.removeSongFromDefaultPlaylist(userId, songId);
        }
        return deleted > 0;
    }
}
