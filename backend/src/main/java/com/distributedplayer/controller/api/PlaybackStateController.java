package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.dto.PlaybackStateRequest;
import com.distributedplayer.model.entity.PlaybackSession;
import com.distributedplayer.repository.PlaybackSessionMapper;
import com.distributedplayer.security.UserDetailsImpl;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

@Tag(name = "播放状态同步", description = "跨设备播放状态上报与查询")
@RestController
@RequestMapping("/api/playback")
public class PlaybackStateController {

    private static final Set<String> VALID_STATES = Set.of("PLAYING", "PAUSED", "IDLE");
    private static final long SESSION_TTL_MINUTES = 10;

    private final PlaybackSessionMapper playbackSessionMapper;

    public PlaybackStateController(PlaybackSessionMapper playbackSessionMapper) {
        this.playbackSessionMapper = playbackSessionMapper;
    }

    @Operation(summary = "上报当前设备播放状态")
    @PutMapping("/state")
    public Result<Void> updateState(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @Valid @RequestBody PlaybackStateRequest request) {
        if (!VALID_STATES.contains(request.getPlayState())) {
            return Result.error(ResultCode.BAD_REQUEST, "无效的播放状态: " + request.getPlayState());
        }

        Long userId = userDetails.getUserId();

        PlaybackSession session = new PlaybackSession();
        session.setUserId(userId);
        session.setSongId(request.getSongId() != null ? request.getSongId() : 0L);
        session.setPlaylistJson(request.getPlaylistJson());
        session.setCurrentIndex(request.getCurrentIndex() != null ? request.getCurrentIndex() : 0);
        session.setPosition(request.getPosition() != null ? request.getPosition() : 0);
        session.setPlayState(request.getPlayState());
        session.setDeviceName(request.getDeviceName() != null ? request.getDeviceName() : "");
        session.setUpdatedAt(LocalDateTime.now());

        // 先尝试 insert，主键冲突则 update — 避免并发 select+insert 竞态
        try {
            playbackSessionMapper.insert(session);
        } catch (DuplicateKeyException e) {
            playbackSessionMapper.updateById(session);
        }
        return Result.success();
    }

    @Operation(summary = "查询当前帐号远端设备播放状态")
    @GetMapping("/state")
    public Result<Map<String, Object>> getState(
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        Long userId = userDetails.getUserId();
        PlaybackSession session = playbackSessionMapper.selectById(userId);
        if (session == null || session.getUpdatedAt() == null) {
            return Result.success(null);
        }

        // 检查 session 是否过期 (超过 SESSION_TTL_MINUTES 分钟无心跳视为离线)
        long minutesSinceUpdate = Duration.between(session.getUpdatedAt(), LocalDateTime.now()).toMinutes();
        if (minutesSinceUpdate > SESSION_TTL_MINUTES) {
            return Result.success(null);
        }

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("songId", session.getSongId());
        data.put("playlistJson", session.getPlaylistJson());
        data.put("currentIndex", session.getCurrentIndex());
        data.put("position", session.getPosition());
        data.put("playState", session.getPlayState());
        data.put("deviceName", session.getDeviceName());
        data.put("updatedAt", session.getUpdatedAt().toString());
        return Result.success(data);
    }
}
