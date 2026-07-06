-- 鸿蒙悦音 - 数据库初始化脚本
-- 架构 + type字段 + 种子数据（10首示例 + 41首游戏原声 + 3个公共歌单）

-- ============================================================
-- 建表
-- ============================================================

CREATE TABLE IF NOT EXISTS t_user (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    openid      VARCHAR(128),
    email       VARCHAR(255),
    password    VARCHAR(255),
    auth_type   TINYINT       COMMENT '0=华为 1=邮箱',
    nickname    VARCHAR(100),
    avatar_url  VARCHAR(500),
    theme       TINYINT       DEFAULT 0 COMMENT '0=默认 1=深色',
    status      TINYINT       DEFAULT 0 COMMENT '0=正常 1=封禁',
    created_at  DATETIME      DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_openid (openid),
    UNIQUE KEY uk_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_song (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    song_id     VARCHAR(128)  COMMENT '在线歌曲唯一ID',
    title       VARCHAR(255)  NOT NULL,
    artist      VARCHAR(255),
    album       VARCHAR(255),
    duration    INT,
    cover_url   VARCHAR(500),
    lyrics_url  VARCHAR(500),
    play_url    VARCHAR(500),
    status      TINYINT       DEFAULT 0 COMMENT '0=正常 1=下架',
    created_at  DATETIME      DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_song_id (song_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_playlist (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    name        VARCHAR(100)  NOT NULL,
    cover_url   VARCHAR(500),
    description VARCHAR(500),
    user_id     BIGINT,
    type        TINYINT       NOT NULL DEFAULT 0 COMMENT '0=私人 1=公共',
    status      TINYINT       DEFAULT 0 COMMENT '0=正常 1=下架',
    created_at  DATETIME      DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME      DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_user_id (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_playlist_song (
    playlist_id BIGINT,
    song_id     BIGINT,
    sort_order  INT           DEFAULT 0,
    added_at    DATETIME      DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (playlist_id, song_id),
    INDEX idx_song_id (song_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_favorite (
    user_id     BIGINT,
    song_id     BIGINT,
    created_at  DATETIME      DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, song_id),
    INDEX idx_song_id (song_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_play_history (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id     BIGINT,
    song_id     BIGINT,
    progress    INT           DEFAULT 0,
    played_at   DATETIME      DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_user_id (user_id),
    INDEX idx_song_id (song_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS t_admin (
    id          BIGINT PRIMARY KEY AUTO_INCREMENT,
    username    VARCHAR(50)   NOT NULL,
    password    VARCHAR(255)  NOT NULL,
    created_at  DATETIME      DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 默认管理员 admin / admin123
INSERT IGNORE INTO t_admin (username, password) VALUES
('admin', '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi');

-- ============================================================
-- 种子歌曲
-- ============================================================

INSERT IGNORE INTO t_song (song_id, title, artist, album, duration, cover_url, play_url, status) VALUES
('s001', '晴天', '周杰伦', '叶惠美', 269, 'https://picsum.photos/200', '', 0),
('s002', '七里香', '周杰伦', '七里香', 299, 'https://picsum.photos/201', '', 0),
('s003', '夜曲', '周杰伦', '十一月的萧邦', 226, 'https://picsum.photos/202', '', 0),
('s004', '稻香', '周杰伦', '魔杰座', 223, 'https://picsum.photos/203', '', 0),
('s005', '青花瓷', '周杰伦', '我很忙', 237, 'https://picsum.photos/204', '', 0),
('s006', '简单爱', '周杰伦', '范特西', 271, 'https://picsum.photos/205', '', 0),
('s007', '起风了', '买辣椒也用券', '起风了', 325, 'https://picsum.photos/206', '', 0),
('s008', '错位时空', '艾辰', '错位时空', 203, 'https://picsum.photos/207', '', 0),
('s009', '孤勇者', '陈奕迅', '孤勇者', 257, 'https://picsum.photos/208', '', 0),
('s010', '年少有为', '李荣浩', '耳朵', 281, 'https://picsum.photos/209', '', 0),
('rim011', 'Pav Eta', 'Alpha', '游戏原声', 0, 'https://picsum.photos/seed/rim011/200', '', 0),
('rim012', 'IV', 'Athletics', '游戏原声', 0, 'https://picsum.photos/seed/rim012/200', '', 0),
('rim013', '花开·半夏', 'Gienho.K', '游戏原声', 0, 'https://picsum.photos/seed/rim013/200', '', 0),
('rim014', 'Fractal', 'hideyuki hashimoto', '游戏原声', 0, 'https://picsum.photos/seed/rim014/200', '', 0),
('rim015', 'Reminiscence', 'Johannes Bornlöf', '游戏原声', 0, 'https://picsum.photos/seed/rim015/200', '', 0),
('rim016', 'Used to Be', 'Jurrivh', '游戏原声', 0, 'https://picsum.photos/seed/rim016/200', '', 0),
('rim017', 'Slow Down', 'Madnap,Pauline Herr', '游戏原声', 0, 'https://picsum.photos/seed/rim017/200', '', 0),
('rim018', '暮秋沉眠', 'MoreanP', '游戏原声', 0, 'https://picsum.photos/seed/rim018/200', '', 0),
('rim019', 'ymt   Frequency', 'Nao', '游戏原声', 0, 'https://picsum.photos/seed/rim019/200', '', 0),
('rim020', '❀', 'nevva', '游戏原声', 0, 'https://picsum.photos/seed/rim020/200', '', 0),
('rim021', '凌晨2点的2分20秒', 'SamueWang', '游戏原声', 0, 'https://picsum.photos/seed/rim021/200', '', 0),
('rim022', '嗯（slow ver）', 'Seto', '游戏原声', 0, 'https://picsum.photos/seed/rim022/200', '', 0),
('rim023', 'Ø', 'the tumbled sea', '游戏原声', 0, 'https://picsum.photos/seed/rim023/200', '', 0),
('rim024', '04 01', 'Xeuphoria', '游戏原声', 0, 'https://picsum.photos/seed/rim024/200', '', 0),
('rim025', 'eternal moment', 'yutaka hirasaka', '游戏原声', 0, 'https://picsum.photos/seed/rim025/200', '', 0),
('rim026', '赋生 冷空气', 'Zzh', '游戏原声', 0, 'https://picsum.photos/seed/rim026/200', '', 0),
('rim027', 'η', 'α·Pav', '游戏原声', 0, 'https://picsum.photos/seed/rim027/200', '', 0),
('rim028', '素问', '九鸢Pro', '游戏原声', 0, 'https://picsum.photos/seed/rim028/200', '', 0),
('rim029', 'たぐいまれる', '別野加奈', '游戏原声', 0, 'https://picsum.photos/seed/rim029/200', '', 0),
('rim030', '春风吹', '方大同', '游戏原声', 0, 'https://picsum.photos/seed/rim030/200', '', 0),
('rim031', '忙碌的生活「人山人海」', '时空储蓄罐', '游戏原声', 0, 'https://picsum.photos/seed/rim031/200', '', 0),
('rim032', 'Rain', '木子', '游戏原声', 0, 'https://picsum.photos/seed/rim032/200', '', 0),
('rim033', '她说', '林俊杰', '游戏原声', 0, 'https://picsum.photos/seed/rim033/200', '', 0),
('rim034', '一天一天（钢琴纯音乐）', '桑子', '游戏原声', 0, 'https://picsum.photos/seed/rim034/200', '', 0),
('rim035', '私の嘘～PianoSolo', '横山克', '游戏原声', 0, 'https://picsum.photos/seed/rim035/200', '', 0),
('rim036', '澜', '江皓南', '游戏原声', 0, 'https://picsum.photos/seed/rim036/200', '', 0),
('rim037', '澜', '江皓南', '游戏原声', 0, 'https://picsum.photos/seed/rim037/200', '', 0),
('rim038', '沙皮', '未知', '游戏原声', 0, 'https://picsum.photos/seed/rim038/200', '', 0),
('rim039', '秋天是倒放的春天', '灏灏灏仔', '游戏原声', 0, 'https://picsum.photos/seed/rim039/200', '', 0),
('rim040', '森之雨', '阿尔卑斯猫', '游戏原声', 0, 'https://picsum.photos/seed/rim040/200', '', 0),
('rim041', 'nop', '陈越龙', '游戏原声', 0, 'https://picsum.photos/seed/rim041/200', '', 0),
('rim042', '和煦的糖果风', 'Candy Wind', '游戏原声', 0, 'https://picsum.photos/seed/rim042/200', '', 0),
('rim043', '夏日、教室与望着窗外的我', 'Candy Wind', '游戏原声', 0, 'https://picsum.photos/seed/rim043/200', '', 0),
('rim044', '羽梦', 'Elathan', '游戏原声', 0, 'https://picsum.photos/seed/rim044/200', '', 0),
('rim045', '你是落日弥漫的橘，天边透亮的星', 'Hea2t', '游戏原声', 0, 'https://picsum.photos/seed/rim045/200', '', 0),
('rim046', '日暮银河别在梦里', 'Hea2t', '游戏原声', 0, 'https://picsum.photos/seed/rim046/200', '', 0),
('rim047', '日暮里', 'JINBAO', '游戏原声', 0, 'https://picsum.photos/seed/rim047/200', '', 0),
('rim048', '♡hush', 'nevva', '游戏原声', 0, 'https://picsum.photos/seed/rim048/200', '', 0),
('rim049', '秋日酷甜粉嫩休闲少女', '小冬', '游戏原声', 0, 'https://picsum.photos/seed/rim049/200', '', 0),
('rim050', '远书', '忘乡', '游戏原声', 0, 'https://picsum.photos/seed/rim050/200', '', 0),
('rim051', '破碎在冬日里的誓言', '饭碗的彼岸', '游戏原声', 0, 'https://picsum.photos/seed/rim051/200', '', 0);

-- ============================================================
-- 公共歌单
-- ============================================================

INSERT INTO t_playlist (name, cover_url, description, user_id, type, status) VALUES
('热门推荐', 'https://picsum.photos/300', '每日精选热门好歌', 0, 1, 0);
SET @pl_hot = LAST_INSERT_ID();

INSERT INTO t_playlist (name, cover_url, description, user_id, type, status) VALUES
('新歌速递', 'https://picsum.photos/301', '最新上线的热门单曲', 0, 1, 0);
SET @pl_new = LAST_INSERT_ID();

INSERT INTO t_playlist (name, cover_url, description, user_id, type, status) VALUES
('游戏原声', 'https://picsum.photos/400', 'P-Music 游戏模组音乐合集', 0, 1, 0);
SET @pl_game = LAST_INSERT_ID();

-- ============================================================
-- 歌单-歌曲关联（用变量，不硬编码 ID）
-- ============================================================

-- 热门推荐 → s001~s005
INSERT INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES
(@pl_hot, (SELECT id FROM t_song WHERE song_id = 's001'), 1),
(@pl_hot, (SELECT id FROM t_song WHERE song_id = 's002'), 2),
(@pl_hot, (SELECT id FROM t_song WHERE song_id = 's003'), 3),
(@pl_hot, (SELECT id FROM t_song WHERE song_id = 's004'), 4),
(@pl_hot, (SELECT id FROM t_song WHERE song_id = 's005'), 5);

-- 新歌速递 → s006~s010
INSERT INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES
(@pl_new, (SELECT id FROM t_song WHERE song_id = 's006'), 1),
(@pl_new, (SELECT id FROM t_song WHERE song_id = 's007'), 2),
(@pl_new, (SELECT id FROM t_song WHERE song_id = 's008'), 3),
(@pl_new, (SELECT id FROM t_song WHERE song_id = 's009'), 4),
(@pl_new, (SELECT id FROM t_song WHERE song_id = 's010'), 5);

-- 游戏原声 → rim011~rim051 (41首)
INSERT INTO t_playlist_song (playlist_id, song_id, sort_order) VALUES
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim011'), 1),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim012'), 2),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim013'), 3),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim014'), 4),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim015'), 5),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim016'), 6),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim017'), 7),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim018'), 8),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim019'), 9),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim020'), 10),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim021'), 11),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim022'), 12),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim023'), 13),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim024'), 14),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim025'), 15),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim026'), 16),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim027'), 17),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim028'), 18),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim029'), 19),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim030'), 20),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim031'), 21),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim032'), 22),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim033'), 23),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim034'), 24),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim035'), 25),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim036'), 26),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim037'), 27),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim038'), 28),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim039'), 29),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim040'), 30),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim041'), 31),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim042'), 32),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim043'), 33),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim044'), 34),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim045'), 35),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim046'), 36),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim047'), 37),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim048'), 38),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim049'), 39),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim050'), 40),
(@pl_game, (SELECT id FROM t_song WHERE song_id = 'rim051'), 41);
