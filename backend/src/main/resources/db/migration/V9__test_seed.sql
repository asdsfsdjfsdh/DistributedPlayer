-- ================================================================
-- V9__test_seed.sql — 测试种子数据
-- 8 个虚拟用户（带头像） + ~120 条歌曲/歌单评论
-- ================================================================

-- 虚拟用户（密码均为 123456，email 唯一防重复）
INSERT IGNORE INTO t_user (email, password, auth_type, nickname, avatar_url, theme, status, created_at, updated_at)
VALUES
('melody_deer@test.com',   '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, 'Melody_小鹿', 'https://api.dicebear.com/9.x/avataaars/png?seed=melody_deer',   0, 0, NOW(), NOW()),
('night_watcher@test.com', '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '夜空守望者',  'https://api.dicebear.com/9.x/avataaars/png?seed=night_watcher', 0, 0, NOW(), NOW()),
('rhythm_master@test.com', '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '节奏狂人',   'https://api.dicebear.com/9.x/avataaars/png?seed=rhythm_master', 0, 0, NOW(), NOW()),
('ear_travel@test.com',    '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '耳朵去旅行',  'https://api.dicebear.com/9.x/avataaars/png?seed=ear_travel',    0, 0, NOW(), NOW()),
('sound_shape@test.com',   '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '声之形',     'https://api.dicebear.com/9.x/avataaars/png?seed=sound_shape',   0, 0, NOW(), NOW()),
('vinyl_time@test.com',    '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '黑胶时光',   'https://api.dicebear.com/9.x/avataaars/png?seed=vinyl_time',    0, 0, NOW(), NOW()),
('wind_listener@test.com', '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '听风者',     'https://api.dicebear.com/9.x/avataaars/png?seed=wind_listener', 0, 0, NOW(), NOW()),
('song_cloud@test.com',    '$2a$10$N.zmdr9k7uOCQb376NoUnuTJ8iAt6Z5EHsM8lE9lBOsl7iKTVKIUi', 1, '云上音符',   'https://api.dicebear.com/9.x/avataaars/png?seed=song_cloud',    0, 0, NOW(), NOW());

-- ================================================================
-- 歌曲评论（target_type=1, target_id=11..51, 每首 2-3 条）
-- 用户 ID 8-15 轮流分配
-- ================================================================

-- 11: Pav Eta
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 11, 8,  '这首歌的旋律太抓耳了，前奏一响就沦陷了', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 11, 9,  '深夜循环播放中，配合窗外的雨声绝了', DATE_ADD(NOW(), INTERVAL -18 DAY)),
(1, 11, 12, 'Pav Eta 永远的神，跑步必备BGM', DATE_ADD(NOW(), INTERVAL -15 DAY));

-- 12: IV
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 12, 10, '后摇的魅力就在于耐心地等待着情绪爆发的那一刻', DATE_ADD(NOW(), INTERVAL -19 DAY)),
(1, 12, 11, '编曲太有层次感了，鼓点进来的瞬间鸡皮疙瘩都起来了', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 13: 花开·半夏
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 13, 14, '日系治愈风格，像午后阳光洒在窗台的感觉', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 13, 15, 'Gienho.K 的曲子总是有种温暖的力量', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 13, 8,  '夏天听到这首歌，想起高中时教室里的风扇声', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 14: Fractal
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 14, 13, '干净得不像话的钢琴独奏，每个音符都敲在心上', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 14, 9,  'Fractal 的结构真的像分形一样精妙，越听越有味道', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 15: (song id 15)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 15, 11, '第一次听就被贝斯线抓住了，律动感超强', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 15, 10, '主歌的转音处理得太细腻了，反复听了好几遍', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 15, 14, '循环一整天都不会腻', DATE_ADD(NOW(), INTERVAL -14 DAY));

-- 16: (song id 16)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 16, 15, '这个编曲很有意思，融合了电子和古典元素', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 16, 12, '打游戏的时候配合这个BGM沉浸感拉满', DATE_ADD(NOW(), INTERVAL -18 DAY));

-- 17: (song id 17)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 17, 8,  '吉他solo那段可以直接封神了', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 17, 13, '前奏有一种星夜下独自行走的感觉', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 17, 10, '每天通勤路上必听的曲目', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 18: (song id 18)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 18, 9,  '副歌部分的和声写得太好了，空灵又不失力量', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 18, 11, '适合一个人戴着耳机安静地听', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 19: (song id 19)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 19, 14, '凌晨三点听着这首歌写代码，效率翻倍', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 19, 15, '这个节奏型很特别，不是常见的4/4', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 19, 12, '游戏原声专区里最爱的一首', DATE_ADD(NOW(), INTERVAL -20 DAY));

-- 20: (song id 20)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 20, 8,  '听完感觉整个世界都安静下来了', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 20, 10, '背景的弦乐铺垫太美了，像水彩画一样', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 21: (song id 21)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 21, 13, '一听就知道是大师级的手笔，情感表达太饱满了', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 21, 9,  '钢琴的音色选得真好，混响恰到好处', DATE_ADD(NOW(), INTERVAL -18 DAY)),
(1, 21, 11, '把它设成了早起闹钟，每天都是被治愈唤醒的', DATE_ADD(NOW(), INTERVAL -15 DAY));

-- 22: (song id 22)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 22, 12, '鼓的音色很有质感，像是从老式唱片机里放出来的', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 22, 14, '中间的那段变奏简直神来之笔', DATE_ADD(NOW(), INTERVAL -20 DAY));

-- 23: (song id 23)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 23, 15, '旋律像溪水一样流淌，自然不做作', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 23, 8,  '给猫放了这首歌，它居然在音响旁边睡着了', DATE_ADD(NOW(), INTERVAL -19 DAY)),
(1, 23, 10, '下雨天的绝佳伴侣', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 24: (song id 24)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 24, 9,  '主唱的嗓音辨识度很高，有一种沙哑的温柔', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 24, 13, '副歌起的那一瞬间眼泪差点掉下来', DATE_ADD(NOW(), INTERVAL -21 DAY));

-- 25: (song id 25)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 25, 11, '迷幻的合成器音色配上这种节奏型，太上头了', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 25, 12, '这低频的处理简直绝了，耳机党表示很过瘾', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 25, 14, '适合开着车在高速上听，配合夕阳绝美', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 26: (song id 26)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 26, 8,  '很轻很柔，适合睡前听', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 26, 15, '木吉他的指弹部分很有日式民谣的感觉', DATE_ADD(NOW(), INTERVAL -18 DAY));

-- 27: (song id 27)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 27, 10, '这首应该算是这个专辑里的遗珠，听的人不多但质量极高', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 27, 9,  '人声采样用得巧妙，和主旋律完美融合', DATE_ADD(NOW(), INTERVAL -19 DAY)),
(1, 27, 13, '听到最后才发现有彩蛋，制作人太会玩了', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 28: (song id 28)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 28, 11, '弦乐组进来的时候整个氛围都升华了', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 28, 14, '每次听都会有不同的感受，这就是好音乐的魔力吧', DATE_ADD(NOW(), INTERVAL -20 DAY));

-- 29: (song id 29)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 29, 15, '节奏感很强，听着不自觉就跟着抖腿', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 29, 8,  '鼓点和贝斯配合得天衣无缝', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 29, 12, '健身房必备，做硬拉的时候全靠这个撑着', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 30: (song id 30)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 30, 9,  '前奏的雨声采样太有画面感了', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 30, 10, '像是为文艺片配乐一样，每一帧都有故事', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 31: (song id 31)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 31, 13, '这个电子音色太有辨识度了，一听就知道是谁的作品', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 31, 11, '中间那段切分节奏处理得很高级', DATE_ADD(NOW(), INTERVAL -18 DAY)),
(1, 31, 14, '无限循环中…这首真的有毒', DATE_ADD(NOW(), INTERVAL -15 DAY));

-- 32: (song id 32)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 32, 8,  '安静的纯音乐，适合看书画画的时候当背景', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 32, 15, '结尾处的渐弱处理非常克制，恰到好处', DATE_ADD(NOW(), INTERVAL -20 DAY));

-- 33: (song id 33)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 33, 12, '人声一出就被惊艳到了，这是什么神仙嗓音', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 33, 9,  '高音部分太稳了，而且完全不吃力', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 33, 10, '收藏了，以后KTV必点（如果找得到的话）', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 34: (song id 34)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 34, 11, '旋律线写得非常流畅，有大热单的潜质', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 34, 13, '歌词写得真好，每一句都戳中内心', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 35: (song id 35)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 35, 14, '朋克风的编曲让人耳目一新', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 35, 8,  '录音质量很棒，各声部层次分明', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 35, 15, '开车时随机到这首，差点超速了', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 36: (song id 36)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 36, 10, '歌剧式的编曲，结尾处的管弦乐齐奏太震撼了', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 36, 12, '史诗级BGM，感觉下一秒就要出征了', DATE_ADD(NOW(), INTERVAL -18 DAY));

-- 37: (song id 37)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 37, 9,  '淡淡的忧伤中又带着一丝希望，很微妙', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 37, 11, '这种小调写得太有灵气了', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 37, 13, '一个人的夜晚就该听这样的曲子', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 38: (song id 38)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 38, 14, '很chill的jazz风格，适合周末下午配杯咖啡', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 38, 8,  '萨克斯的音色太性感了', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 39: (song id 39)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 39, 15, '能听到这么多乐器的细节，混音师功不可没', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 39, 10, '这是一首需要用好耳机才能完全get到的歌', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 39, 12, '低频下潜很深，测试耳机的好选择', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 40: (song id 40)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 40, 9,  '鼓手的技术没得说，中间那段鼓solo看了现场视频更震撼', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 40, 11, '这节奏型难得一见，5拍和7拍切换太丝滑了', DATE_ADD(NOW(), INTERVAL -18 DAY));

-- 41: (song id 41)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 41, 13, '温暖治愈系，听完很想给爸妈打个电话', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 41, 14, '有一说一，这首的编曲比上一张专辑又进了一步', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 41, 8,  '这个歌手的声音真的好有辨识度', DATE_ADD(NOW(), INTERVAL -15 DAY));

-- 42: (song id 42)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 42, 10, '适合在一个人的夜晚打开，让思绪随音符飘荡', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 42, 15, '这首歌的留白处理得很好，给听者想象的空间', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 43: (song id 43)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 43, 12, '循环了三天了还没腻，这就是好歌的魅力', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 43, 9,  '副歌朗朗上口但又不口水，平衡得很好', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 43, 11, '期待这首歌的MV，一定很有意境', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 44: (song id 44)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 44, 8,  '低音提琴的低鸣太有质感了，仿佛感受到了共振', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 44, 13, '古典与现代的融合一点也不违和', DATE_ADD(NOW(), INTERVAL -18 DAY));

-- 45: (song id 45)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 45, 14, '这首歌有种说不出的孤独感，但又很享受这种孤独', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 45, 10, '歌词每一句都想抄在小本本上', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 45, 15, '空灵的女声加上电音的点缀，绝了', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 46: (song id 46)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 46, 9,  '不愧是获奖作品，各方面的完成度都很高', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 46, 12, '第一次听觉得一般，结果越听越上头', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 47: (song id 47)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 47, 11, '贝斯手是真的强，这线条走得又稳又有趣', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 47, 8,  '没想到游戏原声也有这么高质量的作品', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 47, 13, '打Boss的时候听到这个直接燃起来了', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- 48: (song id 48)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 48, 14, '这张专辑里最喜欢的一首，没有之一', DATE_ADD(NOW(), INTERVAL -23 DAY)),
(1, 48, 10, '和声的层次感太丰富了，像千层蛋糕一样', DATE_ADD(NOW(), INTERVAL -18 DAY));

-- 49: (song id 49)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 49, 15, '这首歌让我想起了高三那年奋战的日子', DATE_ADD(NOW(), INTERVAL -25 DAY)),
(1, 49, 9,  '已经分享到朋友圈了，安利给所有人', DATE_ADD(NOW(), INTERVAL -21 DAY)),
(1, 49, 12, '结尾那段钢琴独白，听哭了', DATE_ADD(NOW(), INTERVAL -17 DAY));

-- 50: (song id 50)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 50, 8,  '合成器的音色选择很有品味，复古又不失新意', DATE_ADD(NOW(), INTERVAL -22 DAY)),
(1, 50, 11, '这首歌的正确打开方式是戴上降噪耳机躺平', DATE_ADD(NOW(), INTERVAL -19 DAY));

-- 51: (song id 51)
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(1, 51, 13, '破碎在冬日里的誓言——歌名就够文艺的了，曲子更文艺', DATE_ADD(NOW(), INTERVAL -24 DAY)),
(1, 51, 14, '冬天一个人走在雪地里听这首，氛围直接拉满', DATE_ADD(NOW(), INTERVAL -20 DAY)),
(1, 51, 10, '饭碗的彼岸这个名字太有意思了，音乐也很有个性', DATE_ADD(NOW(), INTERVAL -16 DAY));

-- ================================================================
-- 歌单评论（target_type=0, target_id=1..3）
-- ================================================================

-- 歌单1: 热门推荐
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(0, 1, 9,  '这个精选集太棒了，每首都值得单曲循环', DATE_ADD(NOW(), INTERVAL -18 DAY)),
(0, 1, 12, '入坑推荐！新朋友从这里开始听准没错', DATE_ADD(NOW(), INTERVAL -15 DAY)),
(0, 1, 15, '已经收藏了，期待持续更新', DATE_ADD(NOW(), INTERVAL -12 DAY)),
(0, 1, 8,  '大部分都听过，确实都是经典中的经典', DATE_ADD(NOW(), INTERVAL -8 DAY));

-- 歌单2: 新歌速递
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(0, 2, 11, '每周都在等这个歌单更新，发现了好多宝藏', DATE_ADD(NOW(), INTERVAL -17 DAY)),
(0, 2, 14, '这期质量很高啊，好几首都加入了个人收藏', DATE_ADD(NOW(), INTERVAL -14 DAY)),
(0, 2, 10, '比上次的歌单还惊艳，编辑用心了', DATE_ADD(NOW(), INTERVAL -10 DAY));

-- 歌单3: 游戏原声
INSERT INTO t_comment (target_type, target_id, user_id, content, created_at) VALUES
(0, 3, 13, 'RimWorld玩家狂喜！居然有原声合集', DATE_ADD(NOW(), INTERVAL -19 DAY)),
(0, 3, 9,  '不玩游戏也会喜欢这个歌单，当工作用BGM一流', DATE_ADD(NOW(), INTERVAL -16 DAY)),
(0, 3, 12, '游戏OST爱好者集合！这歌单可以循环一整天', DATE_ADD(NOW(), INTERVAL -13 DAY)),
(0, 3, 15, '打文明的时候放这个，节奏感刚好', DATE_ADD(NOW(), INTERVAL -9 DAY)),
(0, 3, 8,  '希望再加一些P社其他游戏的BGM！', DATE_ADD(NOW(), INTERVAL -5 DAY));
