-- V6: ranking tables + seed data

CREATE TABLE IF NOT EXISTS t_ranking (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    name        VARCHAR(100) NOT NULL,
    type_key    VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    status      TINYINT DEFAULT 0,
    sort_order  INT DEFAULT 0,
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_ranking_item (
    id            BIGINT PRIMARY KEY AUTO_INCREMENT,
    ranking_id    BIGINT NOT NULL,
    song_id       BIGINT NOT NULL,
    rank_position INT NOT NULL,
    tag           VARCHAR(10) DEFAULT '',
    score         DECIMAL(12,2) DEFAULT 0,
    rank_change   INT DEFAULT 0,
    updated_at    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_rank_song (ranking_id, song_id),
    INDEX idx_rank_pos (ranking_id, rank_position),
    INDEX idx_ranking (ranking_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- seed 3 ranking definitions
INSERT INTO t_ranking (name, type_key, description, sort_order) VALUES
('热门榜', 'hot',    '近7天播放量排行', 1),
('新歌榜', 'new',    '新歌热度排行',     2),
('飙升榜', 'rising', '24h播放增长率排行', 3)
ON DUPLICATE KEY UPDATE name = VALUES(name);
