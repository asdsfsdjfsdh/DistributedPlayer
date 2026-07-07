package com.distributedplayer.model.vo;

/**
 * 歌曲元数据响应 — 供客户端缓存机制预查询
 *
 * - fileSize:    音频文件字节数，用于断点续传/空间检查
 * - coverUrl:    封面 URL（与歌曲详情一致）
 * - lyricsUrl:   歌词文件 URL 或内嵌文本标识
 * - lyricsAvailable: 后端是否能提供 LRC 文本内容
 * - durationMs:  时长毫秒，便于客户端 UI 预清空进度条
 */
public class SongMetaVO {

    private Long id;
    private Long fileSize;
    private String coverUrl;
    private String lyricsUrl;
    private Boolean lyricsAvailable;
    private Long durationMs;

    public SongMetaVO() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Long getFileSize() { return fileSize; }
    public void setFileSize(Long fileSize) { this.fileSize = fileSize; }

    public String getCoverUrl() { return coverUrl; }
    public void setCoverUrl(String coverUrl) { this.coverUrl = coverUrl; }

    public String getLyricsUrl() { return lyricsUrl; }
    public void setLyricsUrl(String lyricsUrl) { this.lyricsUrl = lyricsUrl; }

    public Boolean getLyricsAvailable() { return lyricsAvailable; }
    public void setLyricsAvailable(Boolean lyricsAvailable) { this.lyricsAvailable = lyricsAvailable; }

    public Long getDurationMs() { return durationMs; }
    public void setDurationMs(Long durationMs) { this.durationMs = durationMs; }
}