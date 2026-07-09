package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Playlist;
import com.distributedplayer.model.entity.PlaylistFavorite;
import com.distributedplayer.model.entity.PlaylistSong;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.model.vo.PlaylistSearchVO;
import com.distributedplayer.model.vo.PublicPlaylistItemVO;
import com.distributedplayer.repository.PlaylistFavoriteMapper;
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
    private final PlaylistFavoriteMapper playlistFavoriteMapper;

    public PlaylistService(PlaylistMapper playlistMapper, PlaylistSongMapper playlistSongMapper,
                           SongMapper songMapper, PlaylistFavoriteMapper playlistFavoriteMapper) {
        this.playlistMapper = playlistMapper;
        this.playlistSongMapper = playlistSongMapper;
        this.songMapper = songMapper;
        this.playlistFavoriteMapper = playlistFavoriteMapper;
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
        playlist.setType(2);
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

    // ==================== 默认歌单 ====================

    /**
     * 为用户创建默认歌单（我喜欢的音乐，type=0）
     */
    public Playlist createDefaultPlaylist(Long userId) {
        Playlist existing = playlistMapper.selectOne(
                new LambdaQueryWrapper<Playlist>()
                        .eq(Playlist::getUserId, userId)
                        .eq(Playlist::getType, 0)
                        .eq(Playlist::getStatus, 0));
        if (existing != null) {
            return existing;
        }
        Playlist playlist = new Playlist();
        playlist.setName("我喜欢的音乐");
        playlist.setUserId(userId);
        playlist.setType(0);
        playlist.setStatus(0);
        playlist.setDescription("你红心的歌曲都在这里");
        playlistMapper.insert(playlist);
        return playlist;
    }

    /**
     * 获取用户的默认歌单 ID（type=0），不存在则自动创建
     */
    public Long getDefaultPlaylistId(Long userId) {
        Playlist p = playlistMapper.selectOne(
                new LambdaQueryWrapper<Playlist>()
                        .eq(Playlist::getUserId, userId)
                        .eq(Playlist::getType, 0)
                        .eq(Playlist::getStatus, 0));
        if (p == null) {
            p = createDefaultPlaylist(userId);
        }
        return p.getId();
    }

    // ==================== 公开歌单 ====================

    /**
     * 公开歌单列表（官方歌单 type=1），含歌曲数
     */
    public List<PublicPlaylistItemVO> getPublicPlaylistsWithCount(int size) {
        List<Map<String, Object>> rows = playlistMapper.selectPublicPlaylistsWithCount(size);
        List<PublicPlaylistItemVO> result = new ArrayList<>();
        for (Map<String, Object> row : rows) {
            Long id = ((Number) row.get("id")).longValue();
            String name = (String) row.get("name");
            String coverUrl = (String) row.get("cover_url");
            String description = (String) row.get("description");
            Integer songCount = ((Number) row.get("song_count")).intValue();
            result.add(new PublicPlaylistItemVO(id, name, coverUrl, description, songCount));
        }
        return result;
    }

    // ==================== 用户歌单 ====================

    /**
     * 我的歌单（默认歌单 type=0 + 自建歌单 type=2），含歌曲数
     */
    public List<Map<String, Object>> getUserPlaylists(Long userId) {
        List<Map<String, Object>> rows = playlistMapper.selectUserPlaylists(userId);
        List<Map<String, Object>> result = new ArrayList<>();
        for (Map<String, Object> row : rows) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", row.get("id"));
            item.put("name", row.get("name"));
            item.put("coverUrl", row.get("cover_url"));
            item.put("description", row.get("description"));
            item.put("type", row.get("type"));
            item.put("songCount", ((Number) row.get("song_count")).intValue());
            result.add(item);
        }
        return result;
    }

    // ==================== 歌单收藏 ====================

    /**
     * 收藏的歌单列表（收藏的官方歌单），含歌曲数
     */
    public List<Map<String, Object>> getFavoritePlaylists(Long userId) {
        List<PlaylistFavorite> favs = playlistFavoriteMapper.selectList(
                new LambdaQueryWrapper<PlaylistFavorite>()
                        .eq(PlaylistFavorite::getUserId, userId)
                        .orderByDesc(PlaylistFavorite::getCreatedAt));
        if (favs.isEmpty()) return Collections.emptyList();

        List<Long> playlistIds = new ArrayList<>();
        for (PlaylistFavorite f : favs) {
            playlistIds.add(f.getPlaylistId());
        }

        List<Map<String, Object>> rows = playlistMapper.selectFavoritePlaylists(playlistIds);
        List<Map<String, Object>> result = new ArrayList<>();
        for (Map<String, Object> row : rows) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", row.get("id"));
            item.put("name", row.get("name"));
            item.put("coverUrl", row.get("cover_url"));
            item.put("description", row.get("description"));
            item.put("type", row.get("type"));
            item.put("songCount", ((Number) row.get("song_count")).intValue());
            result.add(item);
        }
        return result;
    }

    /**
     * 收藏歌单
     */
    public boolean favoritePlaylist(Long userId, Long playlistId) {
        Playlist playlist = playlistMapper.selectById(playlistId);
        if (playlist == null || playlist.getStatus() != 0) return false;
        if (playlist.getType() == null || playlist.getType() != 1) return false;

        PlaylistFavorite existing = playlistFavoriteMapper.selectOne(
                new LambdaQueryWrapper<PlaylistFavorite>()
                        .eq(PlaylistFavorite::getUserId, userId)
                        .eq(PlaylistFavorite::getPlaylistId, playlistId));
        if (existing != null) return true; // 已收藏，幂等

        PlaylistFavorite fav = new PlaylistFavorite();
        fav.setUserId(userId);
        fav.setPlaylistId(playlistId);
        playlistFavoriteMapper.insert(fav);
        return true;
    }

    /**
     * 取消收藏歌单
     */
    public boolean unfavoritePlaylist(Long userId, Long playlistId) {
        return playlistFavoriteMapper.delete(
                new LambdaQueryWrapper<PlaylistFavorite>()
                        .eq(PlaylistFavorite::getUserId, userId)
                        .eq(PlaylistFavorite::getPlaylistId, playlistId)) > 0;
    }

    // ==================== 默认歌单歌曲操作 ====================

    /**
     * 向默认歌单添加歌曲（红心操作同步）
     */
    public void addSongToDefaultPlaylist(Long userId, Long songId) {
        Long playlistId = getDefaultPlaylistId(userId);
        PlaylistSong existing = playlistSongMapper.selectOne(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getPlaylistId, playlistId)
                        .eq(PlaylistSong::getSongId, songId));
        if (existing != null) return;
        PlaylistSong link = new PlaylistSong();
        link.setPlaylistId(playlistId);
        link.setSongId(songId);
        link.setSortOrder(0);
        playlistSongMapper.insert(link);
    }

    /**
     * 从默认歌单移除歌曲（取消红心同步）
     */
    public void removeSongFromDefaultPlaylist(Long userId, Long songId) {
        Long playlistId = getDefaultPlaylistId(userId);
        playlistSongMapper.delete(
                new LambdaQueryWrapper<PlaylistSong>()
                        .eq(PlaylistSong::getPlaylistId, playlistId)
                        .eq(PlaylistSong::getSongId, songId));
    }

    /**
     * 搜索公开歌单（name + description）
     */
    public Map<String, Object> search(String keyword, int page, int size) {
        Page<Playlist> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<Playlist> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(Playlist::getStatus, 0)
               .eq(Playlist::getType, 1)
               .and(w -> w.like(Playlist::getName, keyword)
                         .or().like(Playlist::getDescription, keyword))
               .orderByDesc(Playlist::getUpdatedAt);
        Page<Playlist> plPage = playlistMapper.selectPage(pageParam, wrapper);

        List<PlaylistSearchVO> vos = new ArrayList<>();
        for (Playlist pl : plPage.getRecords()) {
            Long count = playlistSongMapper.selectCount(
                    new LambdaQueryWrapper<PlaylistSong>()
                            .eq(PlaylistSong::getPlaylistId, pl.getId()));
            vos.add(new PlaylistSearchVO(pl.getId(), pl.getName(), pl.getCoverUrl(),
                    pl.getType(), count.intValue()));
        }

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("records", vos);
        result.put("total", plPage.getTotal());
        result.put("current", plPage.getCurrent());
        result.put("pages", plPage.getPages());
        return result;
    }
}
