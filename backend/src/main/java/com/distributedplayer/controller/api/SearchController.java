package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.PlaylistService;
import com.distributedplayer.service.SongService;
import com.distributedplayer.service.UserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.LinkedHashMap;
import java.util.Map;

@Tag(name = "搜索模块", description = "统一搜索：歌曲、歌手、歌单、用户，支持分页")
@RestController
@RequestMapping("/api")
public class SearchController {

    private final SongService songService;
    private final PlaylistService playlistService;
    private final UserService userService;

    public SearchController(SongService songService, PlaylistService playlistService, UserService userService) {
        this.songService = songService;
        this.playlistService = playlistService;
        this.userService = userService;
    }

    @Operation(summary = "统一搜索")
    @GetMapping("/search")
    public Result<Map<String, Object>> search(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestParam String q,
            @RequestParam(defaultValue = "1") int songsPage,
            @RequestParam(defaultValue = "1") int playlistsPage,
            @RequestParam(defaultValue = "1") int usersPage,
            @RequestParam(defaultValue = "1") int artistsPage,
            @RequestParam(defaultValue = "20") int size) {
        if (q == null || q.isBlank()) {
            return Result.error(400, "搜索关键词不能为空");
        }
        String keyword = q.trim();
        int s = Math.min(size, 30);
        Long currentUserId = userDetails != null ? userDetails.getUserId() : null;

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("songs", songService.search(keyword, songsPage, s));
        result.put("artists", songService.searchArtists(keyword, artistsPage, s));
        result.put("playlists", playlistService.search(keyword, playlistsPage, s));
        result.put("users", userService.search(keyword, usersPage, s, currentUserId));
        return Result.success(result);
    }
}
