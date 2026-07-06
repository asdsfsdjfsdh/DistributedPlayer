package com.distributedplayer.controller.api;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.Result;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.entity.Playlist;
import com.distributedplayer.service.PlaylistService;
import com.distributedplayer.service.SongService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@Tag(name = "公共歌单", description = "无需认证的公开歌单查询")
@RestController
@RequestMapping("/api/public/playlists")
public class PublicPlaylistController {

    private final PlaylistService playlistService;
    private final SongService songService;

    public PublicPlaylistController(PlaylistService playlistService, SongService songService) {
        this.playlistService = playlistService;
        this.songService = songService;
    }

    @Operation(summary = "公开歌单列表")
    @GetMapping
    public Result<Page<Playlist>> list(
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        return Result.success(playlistService.listPublic(page, size));
    }

    @Operation(summary = "公开歌单详情（含歌曲）")
    @GetMapping("/{id}")
    public Result<Map<String, Object>> getDetail(@PathVariable Long id) {
        Map<String, Object> detail = playlistService.getDetail(id);
        if (detail == null) {
            return Result.error(ResultCode.PLAYLIST_NOT_FOUND);
        }
        return Result.success(detail);
    }

    @Operation(summary = "每日推荐（随机10首，同日同结果）")
    @GetMapping("/daily")
    public Result<Map<String, Object>> getDaily() {
        return Result.success(songService.getDaily());
    }
}
