CREATE TABLE t_playback_session (
    user_id BIGINT NOT NULL PRIMARY KEY,
    song_id BIGINT,
    playlist_json TEXT COMMENT 'JSON数组: [songId1, songId2, ...]',
    current_index INT DEFAULT 0,
    position INT DEFAULT 0 COMMENT '播放进度(毫秒)',
    play_state VARCHAR(20) DEFAULT 'IDLE' COMMENT 'PLAYING/PAUSED/IDLE',
    device_name VARCHAR(100),
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES t_user(id),
    FOREIGN KEY (song_id) REFERENCES t_song(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='跨设备播放状态同步';
