-- V8: comment system (polymorphic target: 0=playlist 1=song)

CREATE TABLE IF NOT EXISTS t_comment (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    target_type TINYINT NOT NULL COMMENT '0=歌单 1=单曲',
    target_id   BIGINT  NOT NULL,
    user_id     BIGINT  NOT NULL,
    content     VARCHAR(500) NOT NULL,
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_target (target_type, target_id, created_at),
    INDEX idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
