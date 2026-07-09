package com.distributedplayer.controller.api;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.Result;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.dto.CreatePlaylistRequest;
import com.distributedplayer.model.entity.Playlist;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.PlaylistService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@Tag(name = "歌单模块", description = "歌单CRUD、添加/移除歌曲")
@RestController
@RequestMapping("/api/playlists")
public class PlaylistController {

    private final PlaylistService playlistService;

    public PlaylistController(PlaylistService playlistService) {
        this.playlistService = playlistService;
    }

    @Operation(summary = "我的歌单列表（type=0私人/1公共）")
    @GetMapping
    public Result<Page<Playlist>> list(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestParam(required = false) Integer type,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        return Result.success(playlistService.list(userDetails.getUserId(), type, page, size));
    }

    @Operation(summary = "歌单详情（含歌曲）")
    @GetMapping("/{id}")
    public Result<Map<String, Object>> getDetail(@PathVariable Long id) {
        Map<String, Object> detail = playlistService.getDetail(id);
        if (detail == null) {
            return Result.error(ResultCode.PLAYLIST_NOT_FOUND);
        }
        return Result.success(detail);
    }

    @Operation(summary = "创建歌单")
    @PostMapping
    public Result<Playlist> create(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestBody CreatePlaylistRequest request) {
        if (request.getName() == null || request.getName().isBlank()) {
            return Result.error(ResultCode.BAD_REQUEST);
        }
        Playlist playlist = playlistService.create(
                userDetails.getUserId(), request.getName(),
                request.getDescription(), request.getCoverUrl());
        return Result.success(playlist);
    }

    @Operation(summary = "编辑歌单")
    @PutMapping("/{id}")
    public Result<Void> update(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id,
            @RequestBody CreatePlaylistRequest request) {
        boolean ok = playlistService.update(id, userDetails.getUserId(),
                request.getName(), request.getDescription(), request.getCoverUrl());
        if (!ok) {
            return Result.error(ResultCode.PLAYLIST_DENIED);
        }
        return Result.success();
    }

    @Operation(summary = "删除歌单")
    @DeleteMapping("/{id}")
    public Result<Void> delete(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id) {
        boolean ok = playlistService.delete(id, userDetails.getUserId());
        if (!ok) {
            return Result.error(ResultCode.PLAYLIST_DENIED);
        }
        return Result.success();
    }

    @Operation(summary = "向歌单添加歌曲")
    @PostMapping("/{id}/songs")
    public Result<Void> addSong(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id,
            @RequestBody Map<String, Object> body) {
        Long songId = body.get("songId") != null ? ((Number) body.get("songId")).longValue() : null;
        Integer sortOrder = body.get("sortOrder") != null ? ((Number) body.get("sortOrder")).intValue() : null;
        if (songId == null) {
            return Result.error(ResultCode.BAD_REQUEST);
        }
        boolean ok = playlistService.addSong(id, userDetails.getUserId(), songId, sortOrder);
        if (!ok) {
            return Result.error(ResultCode.SONG_ALREADY_IN_PLAYLIST);
        }
        return Result.success();
    }

    @Operation(summary = "从歌单移除歌曲")
    @DeleteMapping("/{id}/songs/{songId}")
    public Result<Void> removeSong(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id,
            @PathVariable Long songId) {
        boolean ok = playlistService.removeSong(id, userDetails.getUserId(), songId);
        if (!ok) {
            return Result.error(ResultCode.PLAYLIST_SONG_NOT_FOUND);
        }
        return Result.success();
    }

    // ==================== 我的歌单 & 收藏 ====================

    @Operation(summary = "我的歌单（默认+自建）")
    @GetMapping("/my")
    public Result<List<Map<String, Object>>> myPlaylists(
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        return Result.success(playlistService.getUserPlaylists(userDetails.getUserId()));
    }

    @Operation(summary = "收藏的歌单列表")
    @GetMapping("/favorites")
    public Result<List<Map<String, Object>>> favoritePlaylists(
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        return Result.success(playlistService.getFavoritePlaylists(userDetails.getUserId()));
    }

    @Operation(summary = "收藏歌单")
    @PostMapping("/{id}/favorite")
    public Result<Void> favorite(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id) {
        boolean ok = playlistService.favoritePlaylist(userDetails.getUserId(), id);
        if (!ok) {
            return Result.error(ResultCode.PLAYLIST_NOT_FOUND);
        }
        return Result.success();
    }

    @Operation(summary = "取消收藏歌单")
    @DeleteMapping("/{id}/favorite")
    public Result<Void> unfavorite(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long id) {
        boolean ok = playlistService.unfavoritePlaylist(userDetails.getUserId(), id);
        if (!ok) {
            return Result.error(ResultCode.PLAYLIST_NOT_FOUND);
        }
        return Result.success();
    }
}
