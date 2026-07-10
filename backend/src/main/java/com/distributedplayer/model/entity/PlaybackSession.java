package com.distributedplayer.model.entity;

import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;

import java.time.LocalDateTime;

@TableName("t_playback_session")
public class PlaybackSession {

    @TableId
    private Long userId;
    private Long songId;
    private String playlistJson;
    private Integer currentIndex;
    private Integer position;
    private String playState;
    private String deviceName;
    private LocalDateTime updatedAt;

    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }

    public Long getSongId() { return songId; }
    public void setSongId(Long songId) { this.songId = songId; }

    public String getPlaylistJson() { return playlistJson; }
    public void setPlaylistJson(String playlistJson) { this.playlistJson = playlistJson; }

    public Integer getCurrentIndex() { return currentIndex; }
    public void setCurrentIndex(Integer currentIndex) { this.currentIndex = currentIndex; }

    public Integer getPosition() { return position; }
    public void setPosition(Integer position) { this.position = position; }

    public String getPlayState() { return playState; }
    public void setPlayState(String playState) { this.playState = playState; }

    public String getDeviceName() { return deviceName; }
    public void setDeviceName(String deviceName) { this.deviceName = deviceName; }

    public LocalDateTime getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(LocalDateTime updatedAt) { this.updatedAt = updatedAt; }
}
