-- V3: 音频格式切换 OGG → MP3
-- 更新所有歌曲的 file_path 扩展名
UPDATE t_song SET file_path = REPLACE(file_path, '.ogg', '.mp3') WHERE file_path LIKE '%.ogg';

-- 删除旧 OGG 文件引用（如果还有残留）
DELETE FROM t_song WHERE file_path LIKE '%.ogg';

