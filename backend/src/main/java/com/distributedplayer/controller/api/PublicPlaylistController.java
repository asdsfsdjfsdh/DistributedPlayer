package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.model.vo.PublicPlaylistItemVO;
import com.distributedplayer.service.PlaylistService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Tag(name = "公开歌单", description = "无需认证的歌单浏览")
@RestController
@RequestMapping("/api/public/playlists")
public class PublicPlaylistController {

    private final PlaylistService playlistService;

    public PublicPlaylistController(PlaylistService playlistService) {
        this.playlistService = playlistService;
    }

    @Operation(summary = "官方歌单列表（含歌曲数）")
    @GetMapping
    public Result<List<PublicPlaylistItemVO>> list(
            @RequestParam(defaultValue = "9") int size) {
        return Result.success(playlistService.getPublicPlaylistsWithCount(Math.min(size, 30)));
    }
}
