package com.distributedplayer.model.dto;

public class RecordHistoryRequest {
    private Long songId;
    private Integer progress;

    public Long getSongId() { return songId; }
    public void setSongId(Long songId) { this.songId = songId; }
    public Integer getProgress() { return progress; }
    public void setProgress(Integer progress) { this.progress = progress; }
}
