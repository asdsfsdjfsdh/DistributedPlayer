package com.distributedplayer.model.vo;

import com.distributedplayer.model.entity.Song;

/**
 * 歌曲列表项 — 推荐 / 搜索 / 歌单详情等场景的简化视图
 */
public class SongListItemVO {
    private Long id;
    private String title;
    private String artist;
    private String album;
    private Integer duration;
    private String coverUrl;

    public SongListItemVO() {}

    public static SongListItemVO from(Song song) {
        SongListItemVO vo = new SongListItemVO();
        vo.id = song.getId();
        vo.title = song.getTitle();
        vo.artist = song.getArtist();
        vo.album = song.getAlbum();
        vo.duration = song.getDuration();
        vo.coverUrl = song.getCoverUrl();
        return vo;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }

    public String getArtist() { return artist; }
    public void setArtist(String artist) { this.artist = artist; }

    public String getAlbum() { return album; }
    public void setAlbum(String album) { this.album = album; }

    public Integer getDuration() { return duration; }
    public void setDuration(Integer duration) { this.duration = duration; }

    public String getCoverUrl() { return coverUrl; }
    public void setCoverUrl(String coverUrl) { this.coverUrl = coverUrl; }
}
