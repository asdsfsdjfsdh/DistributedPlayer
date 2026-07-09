package com.distributedplayer.model.vo;

public class PlaylistSearchVO {
    private Long id;
    private String name;
    private String coverUrl;
    private Integer type;
    private Integer songCount;

    public PlaylistSearchVO() {}

    public PlaylistSearchVO(Long id, String name, String coverUrl, Integer type, Integer songCount) {
        this.id = id;
        this.name = name;
        this.coverUrl = coverUrl;
        this.type = type;
        this.songCount = songCount;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getCoverUrl() { return coverUrl; }
    public void setCoverUrl(String coverUrl) { this.coverUrl = coverUrl; }
    public Integer getType() { return type; }
    public void setType(Integer type) { this.type = type; }
    public Integer getSongCount() { return songCount; }
    public void setSongCount(Integer songCount) { this.songCount = songCount; }
}
