-- 鸿蒙悦音 V5: 存量收藏数据同步到默认歌单

INSERT INTO t_playlist_song (playlist_id, song_id, sort_order)
SELECT p.id, f.song_id, 0
FROM t_favorite f
JOIN t_playlist p ON p.user_id = f.user_id AND p.type = 0 AND p.status = 0
WHERE NOT EXISTS (
    SELECT 1 FROM t_playlist_song ps
    WHERE ps.playlist_id = p.id AND ps.song_id = f.song_id
);
