# 鸿蒙悦音 - 分布式音乐播放器 实现计划

## 项目背景
打造基于鸿蒙系统的一站式音乐播放应用，覆盖本地音乐扫描管理、在线歌单推荐、歌词同步展示、后台播放控制等核心能力，依托鸿蒙分布式能力实现多设备无缝音乐流转。

- **Bundle**: `com.example.distributedplayer`
- **目标SDK**: 26
- **语言**: ArkTS
- **构建工具**: DevEco Studio + Hvigor

---

## 技术要点

| 技术点 | 关键API | 说明 |
|---|---|---|
| 音频播放 | `@ohos.multimedia.media` AVPlayer | 后台播放、倍速播放、进度控制、播放列表 |
| 本地音乐扫描 | `@ohos.file.fs` + mediaLibrary | 扫描本地音频文件 |
| 在线歌单 | `@ohos.net.http` | 请求公开音乐API获取歌单/歌曲/歌词 |
| 页面导航 | `Navigation` + `NavPathStack` | 首页/歌单详情/播放页/收藏页导航 |
| 分布式流转 | `@ohos.distributedHardware.deviceManager` | 跨设备无缝音乐流转 |
| 服务卡片 | `FormExtensionAbility` + `@bundle` widget | 桌面快捷播放控制卡片 |
| 云数据库 | `@ohos.data.relationalStore` + cloudSwitch | 歌单/收藏/历史多端自动同步 |
| 华为账号登录 | `@ohos.account.appAccount` | 静默登录 / 授权弹窗 |
| 邮箱认证 | 本地密码哈希 + Token | 邮箱注册 / 登录 |

---

## 目录结构

```
liyang/src/main/ets/
│
├── common/                                     # 全局配置与公用数据
│   ├── AppConfig.ets                           # 应用配置读取（API地址、超时、缓存参数），通过 bundleManager.getProfileByAbilitySync 同步加载
│   └── HomeData.ets                            # 首页/我的页面数据结构定义 + Mock 数据 + 工具方法（chunkArray）
│
├── model/                                      # 数据模型层 — 数据库实体 + 本地状态模型
│   ├── Song.ets                                # 歌曲模型（id/title/artist/album/duration/filePath/coverUrl/source/scanTime）
│   ├── Playlist.ets                            # 歌单模型（id/name/coverUrl/userId/type）
│   ├── PlaylistSong.ets                        # 歌单-歌曲关联模型
│   ├── Favorite.ets                            # 收藏记录模型（userId/songId/favoriteTime）
│   ├── PlayHistory.ets                         # 播放历史模型（userId/songId/playTime/progress）
│   ├── UserProfile.ets                         # 用户资料模型（本地缓存）
│   ├── DownloadTask.ets                        # 下载任务状态模型（PENDING/DOWNLOADING/COMPLETED/FAILED + 进度）
│   └── PlaybackSession.ets                     # 播放会话模型（跨设备同步用）
│
├── database/                                   # 数据库层
│   └── DatabaseHelper.ets                      # RelationalStore 初始化与表管理（建表、cloudSwitch注册、版本迁移）
│
├── service/                                    # 服务层 — 核心业务逻辑
│   ├── AudioService.ets                        # AVPlayer 封装 — 播放/暂停/切歌/倍速/播放列表管理/播放历史上报/MediaSession
│   ├── AudioCacheService.ets                   # 在线音频影子下载 — Range分块(256KB)/断点续传(.meta)/tmp→final原子重命名
│   ├── CacheService.ets                        # 缓存目录统一管理 — covers/audio/lyrics 三层目录 + 清理/容量统计 + FNV哈希
│   ├── ImageCacheService.ets                   # 封面图片下载缓存 — HTTP下载→磁盘落盘→CachedImage读取
│   ├── LyricsCacheService.ets                  # 歌词文件缓存 — 本地.lrc 读写
│   ├── MediaSessionService.ets                 # 后台播放会话 — AVSession创建/元数据更新/通知栏控制
│   ├── NetworkService.ets                      # HTTP REST API 客户端 — 统一封装GET/POST/PUT/DELETE + JWT注入 + 响应解析
│   ├── FileScanService.ets                     # 本地音频扫描 — 递归遍历预设目录 → 按扩展名过滤 → 写入song表(source=0)
│   ├── DatabaseService.ets                     # 数据库CRUD封装 — Song/PlayHistory/Favorite 增删查 + 事务批量插入
│   ├── AuthService.ets                         # 认证服务 — 华为账号静默登录/授权弹窗 + 邮箱注册登录 + Token持久化
│   ├── DownloadService.ets                     # 用户主动下载管理 — 全量HTTP下载 → filesDir/downloads/ → 写入song表(source=2)
│   ├── PlaybackStateService.ets                # 播放状态同步 — 定时上报当前设备状态到后端 / 拉取其他设备状态
│   ├── SearchHistoryService.ets                # 搜索历史本地持久化
│   └── SleepTimerService.ets                   # 睡眠定时器 — 倒计时后自动暂停播放
│
├── viewmodel/                                  # 视图模型层
│   └── PlayerViewModel.ets                     # 播放器ViewModel — 封装AudioService状态 → UI可观测绑定
│
├── components/                                 # 可复用UI组件
│   ├── BottomTabBar.ets                        # 底部导航栏 — 4个Tab（首页/搜索/笔记/我的）+ 图标 + 角标
│   ├── CachedImage.ets                         # 网络图片缓存组件 — 优先本地磁盘 → 未命中自动下载 → 占位图兜底
│   ├── DrawerPanel.ets                         # 左侧滑出抽屉 — 用户栏/VIP卡/活动横幅/功能列表3组/清理缓存/退出
│   ├── FeatureCard.ets                         # 首页功能卡片 — 图标+标题+副标题+背景色 → 点击跳转歌单或触发动作
│   ├── HomeTab.ets                             # 首页Tab内容 — 功能卡片区 + Swiper推荐歌曲 + 排行榜入口
│   ├── LoginDialog.ets                         # @CustomDialog 华为账号授权弹窗
│   ├── LyricsView.ets                          # 歌词同步展示组件 — LRC解析/Rolling滚动/当前行高亮
│   ├── MiniPlayerBar.ets                       # 底部迷你播放条 — 模糊封面背景 + 5键金黑控制区（收藏/上下曲/暂停/歌词/队列）
│   ├── PlayControlBar.ets                      # 播放页控制栏 — 进度条/播放/暂停/上下曲/倍速/定时
│   ├── PlaylistDrawer.ets                      # 播放队列底部抽屉 — 当前播放列表/点击切歌/滑动删除
│   ├── PlaylistItem.ets                        # 歌单条目行 — 封面+名称+N首 + ··· 更多按钮
│   ├── PlaylistManageDrawer.ets                # 歌单管理底部抽屉 — 视图切换/创建/排序/恢复/导入
│   ├── PlaylistSongItem.ets                    # 歌单内歌曲行 — 封面+歌名(含标签)+歌手-专辑 + 三点更多按钮 → SongActionSheet
│   ├── ProfileTab.ets                          # 「我的」Tab — 暖棕渐变头部 + 内容标签(音乐/播客/笔记) + 歌单列表 + 创建歌单弹窗
│   ├── RecommendSongItem.ets                   # 首页推荐歌曲行 — 封面+歌名+歌手 + 红心关注按钮
│   ├── SearchBar.ets                           # 搜索栏组件 — 输入框+搜索图标+搜索历史
│   ├── SearchTab.ets                           # 搜索Tab内容 — 搜索入口 + 热门搜索/搜索历史
│   ├── SleepTimerDialog.ets                    # @CustomDialog 睡眠定时器（15/30/60/90分钟）
│   ├── SongActionSheet.ets                     # 歌曲操作上拉抽屉 — 下载/下一首播放/收藏/取消收藏
│   ├── SongCollectionHeader.ets                # 歌单/收藏/搜索结果 通用头部 — 模糊封面+标题/副标题+胶囊按钮+播放全部栏
│   ├── SpeedDialog.ets                         # @CustomDialog 倍速选择（0.5x~2.0x）
│   ├── TabNavBar.ets                           # 通用顶部导航栏 — ☰菜单 title 搜索 更多
│   └── UserProfileHeader.ets                   # 暖棕渐变个人信息头部 — 头像+昵称+统计行(关注/粉丝/等级/时长)+功能按钮行
│
├── pages/                                      # 页面层 — Navigation 路由目标
│   ├── Index.ets                               # 应用入口 — 检查登录状态 → 显示 LoginPage 或 MainPage
│   ├── MainPage.ets                            # 主页面框架 — Navigation + Tabs(4页) + DrawerPanel + MiniPlayerBar + navDestinationBuilder路由表
│   ├── PlayerPage.ets                          # 全屏播放页 — 模糊封面背景/进度条/歌词/控制栏/评论入口
│   ├── PlaylistPage.ets                        # 歌单详情页 — 通用头部 + 歌曲列表 + 播放队列抽屉
│   ├── FavoritesPage.ets                       # 我的收藏 — 通用头部 + 歌曲列表 + 长按取消收藏
│   ├── HistoryPage.ets                         # 最近播放 — 通用头部 + 播放历史列表 + 分页加载
│   ├── SearchPage.ets                          # 搜索页 — 歌曲/歌手/歌单/用户四Tab分页结果 + 一键关注
│   ├── LocalMusicPage.ets                      # 本地音乐页 — 扫描到的歌曲 + 已下载 统一列表 + 播放/删除/重新扫描
│   ├── CommentPage.ets                         # 评论页 — 目标信息头部(模糊封面+播放栏) + 精彩评论置顶 + 最新评论列表 + 底部输入栏
│   ├── LevelPage.ets                           # 等级页 — 听歌时长阶梯等级展示
│   ├── FollowingPage.ets                       # 我的关注 — 用户列表 + 取消关注按钮
│   ├── FollowersPage.ets                       # 我的粉丝 — 用户列表 + 关注/取关按钮
│   └── UserProfilePage.ets                     # 个人中心编辑 — 头像展示/昵称编辑/主题切换/退出登录
│
├── liyangability/                              # Ability 入口
│   └── LiyangAbility.ets                       # 主Ability — AppConfig.init / DatabaseService.init / CacheService.init / AudioService.initMediaSession
│
└── liyangbackupability/                        # 备份恢复 Ability
    └── LiyangBackupAbility.ets                 # 数据备份与恢复
```

---

## 数据库设计

### App 本地 DB（RelationalStore）

| 表 | 说明 | 云同步 |
|---|---|---|
| `song` | 本地歌曲元数据（id=本地路径, source=0） | 否 |
| `playlist` | 歌单离线缓存副本 | 是 |
| `playlist_song` | 歌单歌曲关联 | 是 |
| `favorite` | 收藏记录 | 是 |
| `play_history` | 播放历史 | 是 |

### 数据职责划分

| 存储位置 | 职责 |
|---|---|
| **后端 MySQL** | 用户/密码/在线歌曲/歌单/收藏/历史主数据 |
| **App 本地 DB** | 本地歌曲元数据、离线缓存副本 |
| **cloudSwitch** | 云端表多设备同步 |

---

## 实现阶段

### 第一阶段：基础架构 ✅
- [x] 数据模型定义、数据库初始化
- [x] 桌面图标/启动页/权限/备份恢复
- [x] 认证服务（邮箱 + 华为） + 网络服务
- [x] 登录/注册页 + 导航框架 + module.json5 配置

### 第二阶段：核心功能 P0 ✅
- [x] 本地音乐扫描（FileScanService）
- [x] AVPlayer 播放控制（AudioService）
- [x] 播放页 UI（封面/进度条/歌词）
- [x] 首页音乐发现（功能卡片 + Swiper 推荐区）
- [x] **我的页面**（暖棕渐变头像区 + 统计 + 功能按钮 + 歌单列表）
- [x] **侧边抽屉**（用户栏 + VIP卡 + 活动横幅 + 功能列表 3 组 + 底部按钮）
- [x] **统一导航栏组件** TabNavBar（4 个 Tab 复用）
- [x] **代码重构**：MainPage 拆分为 HomeTab / ProfileTab / DrawerPanel / TabNavBar

### 第三阶段：在线功能 P1
- [x] 在线歌单请求（NetworkService + 后端 API，三种类型歌单体系）
- [x] 收藏管理（本地 + 云端双向同步）
- [x] 歌单创建/编辑
- [x] 搜索功能（本地过滤 + 在线搜索：歌曲/歌手/歌单/用户四类分页）
- [x] **搜索关注增强** — 用户搜索结果一键关注/取关 + isFollowing 状态（后端可选认证）
- [x] 播放历史记录
- [x] UserProfilePage 个人中心编辑
- [x] **关注系统** — 关注/粉丝列表页（FollowingPage / FollowersPage）
- [x] **排行榜** — 首页排行榜卡片（后端 Ranking + 定时刷新）
- [x] **歌单收藏** — 公共歌单收藏/取消（PlaylistFavorite）
- [x] **等级系统** — LevelPage（听歌时长阶梯等级）
- [x] **评论功能** — 歌单/单曲评论（CommentPage：发表/列表/删自己，多态 target，后端 V8）
- [x] **迷你播放栏重设计** — 模糊封面背景 + 5键金黑控制区（收藏/上下曲/暂停/歌词）
- [x] **缓存机制** — 封面磁盘缓存（CachedImage 组件，覆盖播放页/歌单详情/搜索页/头像）
- [x] **缓存机制** — 在线音频影子下载 + 二播本地命中（AudioCacheService + Range 分块）
- [x] **缓存机制** — 歌词加载入口统一（LyricsCacheService, 后端 /lyrics 联调待 Phase E2）
- [x] **缓存机制** — 缓存管理 UI（DrawerPanel「清理缓存」入口, 文件大小显示与一键清理）
- [x] **缓存机制** — 后端 /api/songs/{id}/meta 元数据接口（SongMetaVO + 歌词端点语义修正）

### 第四阶段：鸿蒙特色 P2
- [x] 后台播放（AVSession / 通知栏常驻控制）
- [x] 分布式流转（跨设备播放状态同步：Backend relay + 主动拉取）
- [ ] 服务卡片（FormExtensionAbility）
- [x] 倍速播放控制

---

## 交付成果
- 分布式音乐播放器完整代码
- 本地音乐扫描、在线歌单、歌词同步播放
- 鸿蒙分布式音乐跨设备流转
- 服务卡片快捷播放控制
- 多设备适配与后台播放
- 自定义歌单与收藏管理
- 播放历史记录与歌词同步展示
- 华为账号 + 邮箱双认证用户管理
