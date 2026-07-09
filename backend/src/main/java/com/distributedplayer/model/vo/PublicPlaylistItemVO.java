package com.distributedplayer.model.vo;

/**
 * 公开歌单列表项 — 含歌曲数量
 */
public class PublicPlaylistItemVO {
    private Long id;
    private String name;
    private String coverUrl;
    private String description;
    private Integer songCount;

    public PublicPlaylistItemVO() {}

    public PublicPlaylistItemVO(Long id, String name, String coverUrl, String description, Integer songCount) {
        this.id = id;
        this.name = name;
        this.coverUrl = coverUrl;
        this.description = description;
        this.songCount = songCount;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getCoverUrl() { return coverUrl; }
    public void setCoverUrl(String coverUrl) { this.coverUrl = coverUrl; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public Integer getSongCount() { return songCount; }
    public void setSongCount(Integer songCount) { this.songCount = songCount; }
}
