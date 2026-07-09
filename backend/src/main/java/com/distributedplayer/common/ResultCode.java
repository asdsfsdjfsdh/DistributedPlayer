package com.distributedplayer.common;

/**
 * 响应状态码枚举
 */
public enum ResultCode {

    SUCCESS(200, "操作成功"),
    BAD_REQUEST(400, "请求参数错误"),
    UNAUTHORIZED(401, "未授权，请先登录"),
    FORBIDDEN(403, "无权限访问"),
    NOT_FOUND(404, "资源不存在"),
    INTERNAL_ERROR(500, "服务器内部错误"),

    // 认证相关
    USER_EXISTS(1001, "用户已存在"),
    USER_NOT_FOUND(1002, "用户不存在"),
    PASSWORD_ERROR(1003, "密码错误"),
    ACCOUNT_DISABLED(1004, "账号已被封禁"),
    EMAIL_ALREADY_REGISTERED(1005, "该邮箱已注册"),
    TOKEN_INVALID(1006, "Token无效或已过期"),
    HUAWEI_AUTH_FAILED(1007, "华为授权失败"),

    // 歌曲相关
    SONG_NOT_FOUND(2001, "歌曲不存在"),

    // 歌单相关
    PLAYLIST_NOT_FOUND(2002, "歌单不存在"),
    PLAYLIST_DENIED(2003, "无权操作该歌单"),
    SONG_ALREADY_IN_PLAYLIST(2004, "歌曲已在歌单中"),
    PLAYLIST_SONG_NOT_FOUND(2005, "歌单中无此歌曲"),

    // 收藏相关
    FAVORITE_NOT_FOUND(2006, "收藏记录不存在"),

    // 评论相关
    COMMENT_NOT_FOUND(2007, "评论不存在"),
    COMMENT_DENIED(2008, "无权删除该评论"),

    // 管理员相关
    ADMIN_NOT_FOUND(3001, "管理员不存在"),
    ADMIN_PASSWORD_ERROR(3002, "管理员密码错误"),
    ADMIN_UNAUTHORIZED(3003, "无管理员权限");

    private final int code;
    private final String message;

    ResultCode(int code, String message) {
        this.code = code;
        this.message = message;
    }

    public int getCode() { return code; }
    public String getMessage() { return message; }
}
