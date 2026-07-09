package com.distributedplayer.model.dto;

public class CreateCommentRequest {
    private Integer targetType;
    private Long targetId;
    private String content;

    public Integer getTargetType() { return targetType; }
    public void setTargetType(Integer targetType) { this.targetType = targetType; }
    public Long getTargetId() { return targetId; }
    public void setTargetId(Long targetId) { this.targetId = targetId; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
}
