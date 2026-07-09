package com.distributedplayer.model.vo;

import com.fasterxml.jackson.annotation.JsonProperty;

public class UserSearchVO {
    private Long id;
    private String nickname;
    private String avatarUrl;

    @JsonProperty("isFollowing")
    private Boolean isFollowing;

    public UserSearchVO() {}

    public UserSearchVO(Long id, String nickname, String avatarUrl) {
        this(id, nickname, avatarUrl, false);
    }

    public UserSearchVO(Long id, String nickname, String avatarUrl, Boolean isFollowing) {
        this.id = id;
        this.nickname = nickname;
        this.avatarUrl = avatarUrl;
        this.isFollowing = isFollowing;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public String getNickname() { return nickname; }
    public void setNickname(String nickname) { this.nickname = nickname; }
    public String getAvatarUrl() { return avatarUrl; }
    public void setAvatarUrl(String avatarUrl) { this.avatarUrl = avatarUrl; }
    public Boolean getIsFollowing() { return isFollowing; }
    public void setIsFollowing(Boolean isFollowing) { this.isFollowing = isFollowing; }
}
