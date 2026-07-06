-- V2: MP3 音频文件路径 + 删除无音频种子歌曲 + 重填歌单关联

ALTER TABLE t_song ADD COLUMN file_path VARCHAR(500);

-- 删除无音频的种子歌曲 s001-s010
DELETE FROM t_playlist_song WHERE song_id IN (SELECT id FROM t_song WHERE song_id LIKE 's0%');
DELETE FROM t_song WHERE song_id LIKE 's0%';

-- 填充 rim 歌曲的 OGG 文件路径
UPDATE t_song SET file_path = 'Alpha_Pav_Eta.mp3' WHERE song_id = 'rim011';
UPDATE t_song SET file_path = 'Athletics _ IV.mp3' WHERE song_id = 'rim012';
UPDATE t_song SET file_path = 'Gienho.K _ 花开·半夏.mp3' WHERE song_id = 'rim013';
UPDATE t_song SET file_path = 'hideyuki hashimoto _ Fractal.mp3' WHERE song_id = 'rim014';
UPDATE t_song SET file_path = 'Johannes_Bornlöf_Reminiscence.mp3' WHERE song_id = 'rim015';
UPDATE t_song SET file_path = 'Jurrivh _ Used to Be.mp3' WHERE song_id = 'rim016';
UPDATE t_song SET file_path = 'Madnap,Pauline Herr _ Slow Down.mp3' WHERE song_id = 'rim017';
UPDATE t_song SET file_path = 'MoreanP _ 暮秋沉眠.mp3' WHERE song_id = 'rim018';
UPDATE t_song SET file_path = 'Nao_ymt___Frequency.mp3' WHERE song_id = 'rim019';
UPDATE t_song SET file_path = 'nevva _ ❀.mp3' WHERE song_id = 'rim020';
UPDATE t_song SET file_path = 'SamueWang _ 凌晨2点的2分20秒.mp3' WHERE song_id = 'rim021';
UPDATE t_song SET file_path = 'Seto _ 嗯（slow ver）.mp3' WHERE song_id = 'rim022';
UPDATE t_song SET file_path = 'the tumbled sea _ Ø.mp3' WHERE song_id = 'rim023';
UPDATE t_song SET file_path = 'Xeuphoria_04_01.mp3' WHERE song_id = 'rim024';
UPDATE t_song SET file_path = 'yutaka hirasaka _ eternal moment.mp3' WHERE song_id = 'rim025';
UPDATE t_song SET file_path = 'Zzh_赋生_冷空气.mp3' WHERE song_id = 'rim026';
UPDATE t_song SET file_path = 'α·Pav _ η.mp3' WHERE song_id = 'rim027';
UPDATE t_song SET file_path = '九鸢Pro _ 素问.mp3' WHERE song_id = 'rim028';
UPDATE t_song SET file_path = '別野加奈 _ たぐいまれる.mp3' WHERE song_id = 'rim029';
UPDATE t_song SET file_path = '方大同 _ 春风吹.mp3' WHERE song_id = 'rim030';
UPDATE t_song SET file_path = '时空储蓄罐 _ 忙碌的生活「人山人海」.mp3' WHERE song_id = 'rim031';
UPDATE t_song SET file_path = '木子 _ Rain.mp3' WHERE song_id = 'rim032';
UPDATE t_song SET file_path = '林俊杰_她说.mp3' WHERE song_id = 'rim033';
UPDATE t_song SET file_path = '桑子 _ 一天一天（钢琴纯音乐）.mp3' WHERE song_id = 'rim034';
UPDATE t_song SET file_path = '横山克 _ 私の嘘～PianoSolo.mp3' WHERE song_id = 'rim035';
UPDATE t_song SET file_path = '江皓南 _ 澜.mp3' WHERE song_id = 'rim036';
UPDATE t_song SET file_path = '江皓南_澜.mp3' WHERE song_id = 'rim037';
UPDATE t_song SET file_path = '沙皮.mp3' WHERE song_id = 'rim038';
UPDATE t_song SET file_path = '灏灏灏仔_秋天是倒放的春天.mp3' WHERE song_id = 'rim039';
UPDATE t_song SET file_path = '阿尔卑斯猫_森之雨.mp3' WHERE song_id = 'rim040';
UPDATE t_song SET file_path = '陈越龙 _ nop.mp3' WHERE song_id = 'rim041';
UPDATE t_song SET file_path = 'Candy_Wind _ 和煦的糖果风.mp3' WHERE song_id = 'rim042';
UPDATE t_song SET file_path = 'Candy_Wind _ 夏日、教室与望着窗外的我.mp3' WHERE song_id = 'rim043';
UPDATE t_song SET file_path = 'Elathan _ 羽梦.mp3' WHERE song_id = 'rim044';
UPDATE t_song SET file_path = 'Hea2t _ 你是落日弥漫的橘，天边透亮的星.mp3' WHERE song_id = 'rim045';
UPDATE t_song SET file_path = 'Hea2t _ 日暮银河别在梦里.mp3' WHERE song_id = 'rim046';
UPDATE t_song SET file_path = 'JINBAO _ 日暮里.mp3' WHERE song_id = 'rim047';
UPDATE t_song SET file_path = 'nevva _ ♡hush.mp3' WHERE song_id = 'rim048';
UPDATE t_song SET file_path = '小冬 _ 秋日酷甜粉嫩休闲少女.mp3' WHERE song_id = 'rim049';
UPDATE t_song SET file_path = '忘乡 _ 远书.mp3' WHERE song_id = 'rim050';
UPDATE t_song SET file_path = '饭碗的彼岸 _ 破碎在冬日里的誓言.mp3' WHERE song_id = 'rim051';

-- 重填热门推荐（rim011-rim015）
SET @pl_hot = (SELECT id FROM t_playlist WHERE name = '热门推荐' AND type = 1 LIMIT 1);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_hot, (SELECT id FROM t_song WHERE song_id = 'rim011'), 1);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_hot, (SELECT id FROM t_song WHERE song_id = 'rim012'), 2);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_hot, (SELECT id FROM t_song WHERE song_id = 'rim013'), 3);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_hot, (SELECT id FROM t_song WHERE song_id = 'rim014'), 4);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_hot, (SELECT id FROM t_song WHERE song_id = 'rim015'), 5);

-- 重填新歌速递（rim016-rim020）
SET @pl_new = (SELECT id FROM t_playlist WHERE name = '新歌速递' AND type = 1 LIMIT 1);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_new, (SELECT id FROM t_song WHERE song_id = 'rim016'), 1);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_new, (SELECT id FROM t_song WHERE song_id = 'rim017'), 2);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_new, (SELECT id FROM t_song WHERE song_id = 'rim018'), 3);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_new, (SELECT id FROM t_song WHERE song_id = 'rim019'), 4);
INSERT IGNORE INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES (@pl_new, (SELECT id FROM t_song WHERE song_id = 'rim020'), 5);

-- 共更新 41 首歌曲的 file_path，重填 2 个公共歌单关联