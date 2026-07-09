-- 鸿蒙悦音 V4: 歌单收藏体系 + 类型语义修正

-- ============================================================
-- 1. 新增表: 歌单收藏
-- ============================================================
CREATE TABLE IF NOT EXISTS t_playlist_favorite (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id     BIGINT NOT NULL,
    playlist_id BIGINT NOT NULL,
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_user_playlist (user_id, playlist_id),
    INDEX idx_user_id (user_id),
    INDEX idx_playlist_id (playlist_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- 2. t_playlist.type 注释修正
--    0=默认歌单  1=官方歌单  2=用户自建
-- ============================================================
ALTER TABLE t_playlist MODIFY COLUMN type TINYINT NOT NULL DEFAULT 0 COMMENT '0=默认歌单 1=官方歌单 2=用户自建';

-- ============================================================
-- 3. 为存量正式用户创建默认歌单（我喜欢的音乐）
-- ============================================================
INSERT INTO t_playlist (name, cover_url, description, user_id, type, status)
SELECT '我喜欢的音乐', '', '你红心的歌曲都在这里', u.id, 0, 0
FROM t_user u
WHERE u.status = 0
  AND NOT EXISTS (
    SELECT 1 FROM t_playlist p WHERE p.user_id = u.id AND p.type = 0 AND p.status = 0
  );
