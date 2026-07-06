package com.distributedplayer.controller.api;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.Result;
import com.distributedplayer.model.dto.RecordHistoryRequest;
import com.distributedplayer.security.UserDetailsImpl;
import com.distributedplayer.service.HistoryService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@Tag(name = "播放历史", description = "播放历史记录与查询")
@RestController
@RequestMapping("/api/history")
public class HistoryController {

    private final HistoryService historyService;

    public HistoryController(HistoryService historyService) {
        this.historyService = historyService;
    }

    @Operation(summary = "播放历史列表")
    @GetMapping
    public Result<Page<Map<String, Object>>> listByUser(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        return Result.success(historyService.listByUser(userDetails.getUserId(), page, size));
    }

    @Operation(summary = "记录播放")
    @PostMapping
    public Result<Void> record(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestBody RecordHistoryRequest request) {
        historyService.record(userDetails.getUserId(), request.getSongId(),
                request.getProgress() != null ? request.getProgress() : 0);
        return Result.success();
    }
}
