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
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;

@Tag(name = "播放状态同步", description = "跨设备播放状态上报与查询")
@RestController
@RequestMapping("/api/playback")
public class PlaybackStateController {

    private final PlaybackSessionMapper playbackSessionMapper;

    public PlaybackStateController(PlaybackSessionMapper playbackSessionMapper) {
        this.playbackSessionMapper = playbackSessionMapper;
    }

    @Operation(summary = "上报当前设备播放状态")
    @PutMapping("/state")
    public Result<Void> updateState(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @Valid @RequestBody PlaybackStateRequest request) {
        Long userId = userDetails.getUserId();
        PlaybackSession session = playbackSessionMapper.selectById(userId);
        boolean isNew = (session == null);
        if (isNew) {
            session = new PlaybackSession();
            session.setUserId(userId);
        }

        session.setSongId(request.getSongId());
        session.setPlaylistJson(request.getPlaylistJson());
        session.setCurrentIndex(request.getCurrentIndex() != null ? request.getCurrentIndex() : 0);
        session.setPosition(request.getPosition() != null ? request.getPosition() : 0);
        session.setPlayState(request.getPlayState());
        session.setDeviceName(request.getDeviceName() != null ? request.getDeviceName() : "");
        session.setUpdatedAt(LocalDateTime.now());

        if (isNew) {
            playbackSessionMapper.insert(session);
        } else {
            playbackSessionMapper.updateById(session);
        }
        return Result.success();
    }

    @Operation(summary = "查询当前帐号其它设备播放状态")
    @GetMapping("/state")
    public Result<Map<String, Object>> getState(
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        Long userId = userDetails.getUserId();
        PlaybackSession session = playbackSessionMapper.selectById(userId);
        if (session == null) {
            return Result.error(ResultCode.NOT_FOUND, "暂无其它设备播放记录");
        }

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("songId", session.getSongId());
        data.put("playlistJson", session.getPlaylistJson());
        data.put("currentIndex", session.getCurrentIndex());
        data.put("position", session.getPosition());
        data.put("playState", session.getPlayState());
        data.put("deviceName", session.getDeviceName());
        data.put("updatedAt", session.getUpdatedAt() != null ? session.getUpdatedAt().toString() : null);
        return Result.success(data);
    }
}
