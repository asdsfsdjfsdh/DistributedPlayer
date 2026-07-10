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
  ├── common/
  │   ├── AppConfig.ets              # 应用全局配置
  │   └── HomeData.ets               # 首页/我的/Mock数据与工具类
  ├── model/
  │   ├── Song.ets / Playlist.ets / PlaylistSong.ets
  │   ├── Favorite.ets / PlayHistory.ets / UserProfile.ets
  ├── database/
  │   └── DatabaseHelper.ets
  ├── service/
  │   ├── AudioService.ets           # AVPlayer 封装
  │   ├── FileScanService.ets        # 本地音频扫描
  │   ├── NetworkService.ets         # 在线API请求
  │   ├── DatabaseService.ets        # 数据库CRUD
  │   ├── AuthService.ets            # 认证服务
  │   └── DistributedService.ets     # 分布式流转
  ├── viewmodel/
  │   └── PlayerViewModel.ets
  ├── components/
  │   ├── TabNavBar.ets              # 通用Tab导航栏 ☰ title 🔍 ⋯
  │   ├── HomeTab.ets                # 首页 Tab（功能卡片 + 推荐区）
  │   ├── ProfileTab.ets             # 我的 Tab（渐变头部 + 歌单列表）
  │   ├── DrawerPanel.ets            # 侧边抽屉（用户/VIP/横幅/功能列表）
  │   ├── FeatureCard.ets            # 首页功能卡片
  │   ├── RecommendSongItem.ets      # 推荐歌曲行
  │   ├── UserProfileHeader.ets      # 暖棕渐变个人信息头部
  │   ├── PlaylistItem.ets           # 歌单条目行
  │   ├── MiniPlayerBar.ets          # 底部迷你播放条
  │   ├── BottomTabBar.ets           # 底部导航栏
  │   ├── PlayControlBar.ets         # 播放控制栏
  │   ├── LyricsView.ets             # 歌词同步展示
  │   └── LoginDialog.ets            # 华为登录授权弹窗
  ├── pages/
  │   ├── Index.ets                  # 入口（认证 + MainPage）
  │   ├── MainPage.ets               # 主页框架（Tabs + 抽屉 + 播放栏）
  │   ├── PlayerPage.ets             # 播放页
  │   ├── PlaylistPage.ets           # 歌单详情（TODO）
  │   ├── FavoritesPage.ets          # 收藏（TODO）
  │   ├── SearchPage.ets             # 搜索（TODO）
  │   └── LocalMusicPage.ets         # 本地音乐（TODO）
  ├── widget/
  │   └── MusicCard.ets
  ├── liyangability/
  └── liyangbackupability/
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
