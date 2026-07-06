package com.distributedplayer.controller.api;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.Result;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.FavoriteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@Tag(name = "收藏模块", description = "收藏/取消收藏")
@RestController
@RequestMapping("/api/favorites")
public class FavoriteController {

    private final FavoriteService favoriteService;

    public FavoriteController(FavoriteService favoriteService) {
        this.favoriteService = favoriteService;
    }

    @Operation(summary = "收藏列表")
    @GetMapping
    public Result<Page<Song>> listByUser(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        return Result.success(favoriteService.listByUser(userDetails.getUserId(), page, size));
    }

    @Operation(summary = "添加收藏")
    @PostMapping
    public Result<Void> add(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestBody Map<String, Long> body) {
        Long songId = body.get("songId");
        if (songId == null) {
            return Result.error(ResultCode.BAD_REQUEST);
        }
        favoriteService.add(userDetails.getUserId(), songId);
        return Result.success();
    }

    @Operation(summary = "取消收藏")
    @DeleteMapping("/{songId}")
    public Result<Void> remove(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @PathVariable Long songId) {
        boolean ok = favoriteService.remove(userDetails.getUserId(), songId);
        if (!ok) {
            return Result.error(ResultCode.FAVORITE_NOT_FOUND);
        }
        return Result.success();
    }
}
