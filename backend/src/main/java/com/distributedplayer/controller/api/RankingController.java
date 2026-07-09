package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.model.entity.Ranking;
import com.distributedplayer.service.RankingService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@Tag(name = "榜单模块", description = "榜单列表、榜单项查询")
@RestController
@RequestMapping("/api/rankings")
public class RankingController {

    private final RankingService rankingService;

    public RankingController(RankingService rankingService) {
        this.rankingService = rankingService;
    }

    @Operation(summary = "榜单列表")
    @GetMapping
    public Result<List<Ranking>> list() {
        return Result.success(rankingService.getRankings());
    }

    @Operation(summary = "榜单项")
    @GetMapping("/{id}/items")
    public Result<List<Map<String, Object>>> items(
            @PathVariable Long id,
            @RequestParam(defaultValue = "20") int size) {
        List<Map<String, Object>> items = rankingService.getItems(id, Math.min(size, 50));
        return Result.success(items);
    }
}
