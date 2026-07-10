package com.distributedplayer.model.dto;

import jakarta.validation.constraints.NotBlank;

public class PlaybackStateRequest {

    private Long songId;
    private String playlistJson;
    private Integer currentIndex;
    private Integer position;
    @NotBlank
    private String playState;
    private String deviceName;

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
}
