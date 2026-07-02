# 鸿蒙悦音 - 分布式音乐播放器 实现计划

## 项目背景
打造基于鸿蒙系统的一站式音乐播放应用，覆盖本地音乐扫描管理、在线歌单推荐、歌词同步展示、后台播放控制等核心能力，依托鸿蒙分布式能力实现多设备无缝音乐流转，为用户提供全场景、沉浸式的音乐收听体验。

- **Bundle**: `com.example.distributedplayer`
- **目标SDK**: 26
- **语言**: ArkTS
- **构建工具**: DevEco Studio + Hvigor

---

## 技术要点

| 技术点 | 关键API | 说明 |
|---|---|---|
| 本地音乐扫描 | `@ohos.file.fs` + mediaLibrary | 扫描本地音频文件，按歌手/专辑分类 |
| 在线歌单 | `@ohos.net.http` | 请求公开音乐API获取歌单/歌曲/歌词 |
| 音频播放 | `@ohos.multimedia.media` AVPlayer | 后台播放、倍速播放、进度控制、播放列表 |
| 分布式流转 | `@ohos.distributedHardware.deviceManager` + continuationManager | 跨设备无缝音乐流转 |
| 服务卡片 | `FormExtensionAbility` + `@bundle` widget | 桌面快捷播放控制卡片 |
| 页面导航 | `Navigation` + `NavPathStack` | 首页/歌单详情/播放页/收藏页导航 |
| 列表优化 | `LazyForEach` + `IDataSource` | 虚拟渲染歌曲列表，关键词搜索 |
| 云数据库 | `@ohos.data.relationalStore` + cloudSwitch | 歌单/收藏/历史多端自动同步 |
| 华为账号登录 | `@ohos.account.appAccount` Account Kit | 静默登录 / 授权弹窗 |
| 邮箱认证 | 本地密码哈希 + Token | 邮箱注册 / 登录 |

---

## 目录结构

```
liyang/src/main/ets/
  ├── common/          # 公共工具
  │   └── AppConfig.ets           # 应用全局配置
  ├── model/           # 数据模型
  │   ├── Song.ets
  │   ├── Playlist.ets
  │   ├── PlaylistSong.ets
  │   ├── Favorite.ets
  │   ├── PlayHistory.ets
  │   └── UserProfile.ets
  ├── database/        # 数据库层
  │   └── DatabaseHelper.ets
  ├── service/         # 服务层
  │   ├── AudioService.ets        # AVPlayer 封装
  │   ├── FileScanService.ets     # 本地音频扫描
  │   ├── NetworkService.ets      # 在线API请求
  │   ├── DatabaseService.ets     # 数据库CRUD
  │   ├── AuthService.ets         # 认证服务（华为+邮箱）
  │   └── DistributedService.ets  # 分布式流转
  ├── viewmodel/       # 视图模型
  │   ├── MusicViewModel.ets
  │   └── PlayerViewModel.ets
  ├── components/      # 可复用UI组件
  ├── components/      # 可复用UI组件
  │   ├── LoginDialog.ets         # 华为登录授权弹窗
  │   ├── MusicItem.ets
  │   ├── PlayControlBar.ets
  │   ├── LyricsView.ets
  │   └── SearchBar.ets
  ├── pages/           # 页面
  │   ├── Index.ets               # 音乐首页
  │   ├── PlaylistPage.ets        # 歌单详情
  │   ├── PlayerPage.ets          # 播放页（歌词+控制）
  │   ├── FavoritesPage.ets       # 我的收藏
  │   ├── SearchPage.ets          # 搜索页
  │   ├── LocalMusicPage.ets      # 本地音乐
  │   ├── UserProfilePage.ets     # 个人中心（设置/主题/账号管理）
  │   ├── LoginPage.ets           # 邮箱登录
  │   └── RegisterPage.ets        # 邮箱注册
  ├── widget/          # 服务卡片
  │   └── MusicCard.ets
  ├── liyangability/   # UIAbility 入口
  └── liyangbackupability/
```

---

## 用户认证方案

### 登录方式

| 方式 | 页面/组件 | 说明 |
|---|---|---|
| 华为账号登录 | `LoginDialog.ets` 组件弹窗 | 静默优先，失败时弹出授权 |
| 邮箱登录 | `LoginPage.ets` 独立页面 | 邮箱 + 密码 |
| 邮箱注册 | `RegisterPage.ets` 独立页面 | 邮箱 + 密码 + 昵称 |
| 账号关联 | `UserProfilePage.ets` 内处理 | 已登录后可绑定另一种方式 |

### 认证流程

```
应用启动
  ├── 检查本地是否有已登录的 user_id
  │     ├── 华为账号：静默获取 openid → 匹配到 user → 自动登录
  │     ├── 邮箱：token 有效 → 自动登录
  │     ├── 邮箱：token 过期 → 跳转 LoginPage
  │     └── 无记录 → 进入游客模式（可浏览，不可收藏/评论）
  └── 用户手动操作
        ├── 点击"华为登录" → LoginDialog 弹窗
        ├── 点击"邮箱登录" → pushUrl LoginPage
        └── 点击"注册" → pushUrl RegisterPage
```

---

## 数据库设计

### 概述
- 后端 MySQL：用户主数据、在线歌曲、歌单/收藏/历史主数据（详见 @docs/backend-plan.md）
- App 本地 DB (RelationalStore) 与 cloudSwitch 同步：仅存储离线缓存与本地歌曲元数据
- App 不在本地存储 `user_profile`，用户身份由后端 JWT Token 鉴定

### song（纯本地表，不参与云同步）
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | TEXT | 本地文件路径作为唯一标识 |
| title | TEXT | 歌曲名 |
| artist | TEXT | 歌手 |
| album | TEXT | 专辑 |
| duration | INTEGER | 时长(ms) |
| file_path | TEXT | 完整文件路径 |
| cover_url | TEXT | 本地封面图路径 |
| source | INTEGER | 固定为 0（本地扫描） |
| scan_time | INTEGER | 扫描发现时间戳 |

### playlist（云端同步表，后端数据的离线缓存副本）
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | INTEGER | 与后端 playlist.id 对应 |
| name | TEXT | 歌单名称 |
| cover_url | TEXT | 封面图 |
| is_local | INTEGER | 0=在线 1=本地创建 |
| user_id | INTEGER | 归属用户，数据隔离 |
| create_time | INTEGER | 创建时间戳 |
| update_time | INTEGER | 更新时间戳 |

### playlist_song（云端同步表）
| 字段 | 类型 | 说明 |
|---|---|---|
| playlist_id | INTEGER | FK → playlist |
| song_id | TEXT | FK → song |
| sort_order | INTEGER | 排序序号 |
| add_time | INTEGER | 添加时间 |
| PK: (playlist_id, song_id) |

### favorite（云端同步表）
| 字段 | 类型 | 说明 |
|---|---|---|
| user_id | INTEGER | 归属用户，数据隔离 |
| song_id | TEXT | FK → song（在线歌曲ID） |
| favorite_time | INTEGER | 收藏时间 |
| PK: (user_id, song_id) |

### play_history（云端同步表）
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | INTEGER | 自增 |
| user_id | INTEGER | 归属用户，数据隔离 |
| song_id | TEXT | FK → song |
| play_time | INTEGER | 播放时间戳 |
| progress | INTEGER | 播放进度(ms) |

### 数据职责划分
| 存储位置 | 职责 |
|---|---|
| **后端 MySQL** | 用户/密码/在线歌曲/歌单主数据/收藏/历史主数据 |
| **App 本地 DB** | 本地歌曲元数据（source=0）、离线缓存副本 |
| **cloudSwitch** | playlist / favorite / history 离线副本的多设备同步 |

---

## 实现阶段

### 第一阶段：基础架构
- [x] 数据模型定义（Song, Playlist, PlaylistSong, Favorite, PlayHistory）
- [x] UserProfile 数据模型（API模型，fromResponse/toRequestBody）
- [x] 数据库初始化（DatabaseHelper — song本地表 + playlist/playlist_song/favorite/play_history 云端同步表 + setDistributedTables）
- [x] 桌面图标：`$media:layered_image`（应用启动图标）
- [x] 启动页背景：`startWindowBackground` 配色 `$color:start_window_background`
- [x] 权限：`ohos.permission.DISTRIBUTED_DATASYNC`（分布式数据同步）
- [x] 备份恢复：LiyangBackupAbility（backup extension，无 UI）
- [x] 认证服务（AuthService — 邮箱登录 + 邮箱注册 + 华为授权 → 调用后端 API）
- [x] 网络服务（NetworkService — HTTP 基础请求封装，JWT Token 注入）
- [x] LoginPage / RegisterPage — 网易云音乐风格登录/注册页
- [x] LoginDialog 组件（华为账号授权弹窗）
- [ ] 页面导航框架（Navigation + NavPathStack + 所有页面占位骨架）
- [ ] 修改 module.json5（权限/路由/服务卡片配置）

---

## UI 设计规范

### 设计风格
昵称**仿网易云音乐**，核心视觉特征：
- 深色全屏背景 `#1A1A1A`
- 主色调 网易云红 `#EC4141`
- 圆角输入框 + 大圆角按钮
- 简洁、留白、无边框感

### 全局颜色常量

| 常量名 | 色值 | 用途 |
|---|---|---|
| `BG_DARK` | `#1A1A1A` | 页面深色背景 |
| `BG_INPUT` | `#2E2E2E` | 输入框填充色 |
| `RED_PRIMARY` | `#EC4141` | 主按钮、强调色 |
| `TEXT_PRIMARY` | `#FFFFFF` | 标题/正文白色 |
| `TEXT_SECONDARY` | `#B3B3B3` | 副标题/辅助文字 |
| `TEXT_HINT` | `#999999` | 输入框占位符 |
| `BORDER_LIGHT` | `#333333` | 分割线/描边 |

### LoginPage — 邮箱登录页设计稿

```
┌──────────────────────────────────┐
│                                  │  ← 深色全屏背景 #1A1A1A
│          🎵 (emoji图标)          │
│         鸿蒙悦音                  │  ← 白色 28fp Bold
│       你的私人音乐管家            │  ← #B3B3B3 14fp
│                                  │
│   ┌──────────────────────────┐   │
│   │ 📧  请输入邮箱             │   │  ← 圆角12vp 背景#2E2E2E 高48vp
│   └──────────────────────────┘   │
│   ┌──────────────────────────┐   │
│   │ 🔒  请输入密码        👁   │   │  ← 右侧眼睛图标切换明文/密文
│   └──────────────────────────┘   │
│                                  │
│   ┌──────────────────────────┐   │
│   │        登   录             │   │  ← 红色#EC4141 圆角24vp 高48vp
│   └──────────────────────────┘   │
│                                  │
│       ─── 其他登录方式 ───        │  ← #999999 12fp + 两边横线
│                                  │
│   ┌──────────────────────────┐   │
│   │      华为账号登录          │   │  ← 白字红边描边按钮
│   └──────────────────────────┘   │
│                                  │
│      没有账号？立即注册 >        │  ← 底部居中 #999999 点击跳转
│                                  │
└──────────────────────────────────┘
```

**交互逻辑：**
- 邮箱格式校验 → 后端 POST `/api/auth/login`
- 登录成功 → 保存 token + userId → `router.back()`
- 登录失败 → Toast 提示错误信息
- 密码可见切换 → `@State showPassword` + `InputType.Password / Normal`

### RegisterPage — 邮箱注册页设计稿

```
┌──────────────────────────────────┐
│  ← 返回                 注册     │  ← 顶部导航栏 背景#1A1A1A
│                                  │
│   ┌──────────────────────────┐   │
│   │ 👤  请输入昵称             │   │
│   └──────────────────────────┘   │
│   ┌──────────────────────────┐   │
│   │ 📧  请输入邮箱             │   │
│   └──────────────────────────┘   │
│   ┌──────────────────────────┐   │
│   │ 🔒  请输入密码（6-32位）   │   │
│   └──────────────────────────┘   │
│                                  │
│   ┌──────────────────────────┐   │
│   │        注   册             │   │  ← 红色#EC4141 圆角24vp
│   └──────────────────────────┘   │
│                                  │
│      已有账号？立即登录 >        │  ← 底部 #999999
│                                  │
└──────────────────────────────────┘
```

**交互逻辑：**
- 前端校验：昵称非空、邮箱格式、密码≥6位
- 调用后端 POST `/api/auth/register`
- 注册成功 → 自动登录（后端直接返回 token） → `router.back()`
- 失败 → Toast 显示错误（如邮箱已注册）

### 路由导航设计

```
pages/main_pages.json: ["pages/Index", "pages/LoginPage", "pages/RegisterPage"]

启动 → Index.ets
         ├── 未登录状态 → 点击「去登录」Text → router.pushUrl → LoginPage
         │                                                     │
         │                                   ┌─ 邮箱登录 → 后端验证 → 存token → back
         │                                   ├─ 华为登录 → 后端华为授权 → 存token → back
         │                                   └─ 去注册 → router.pushUrl → RegisterPage
         │                                                                │
         │                                              ┌─ 注册成功 → 后端返token → back
         │                                              └─ 已有账号 → router.back → LoginPage
         │
         └── 已登录状态 → 显示主页
```

### 第二阶段：核心功能 P0（MVP）
- [ ] 本地音乐扫描服务（FileScanService）
- [ ] AVPlayer 播放控制（AudioService — 播放/暂停/切歌/进度）
- [ ] 播放页 UI（封面图/进度条/歌词同步展示）
- [ ] 首页音乐列表（LazyForEach + 本地数据源）

### 第三阶段：在线功能 P1
- [ ] 在线歌单请求（NetworkService + 公开音乐API）
- [ ] 收藏管理（本地 + 云端双向同步）
- [ ] 歌单创建/编辑
- [ ] 搜索功能（本地过滤 + 在线搜索）
- [ ] 播放历史记录
- [ ] UserProfilePage 个人中心

### 第四阶段：鸿蒙特色 P2
- [ ] 分布式流转（设备发现 + continuationManager 接力播放）
- [ ] 服务卡片（FormExtensionAbility 桌面快捷控制）
- [ ] 后台播放（AVSession / 通知栏常驻控制）
- [ ] 倍速播放控制

---

## 交付成果
- 分布式音乐播放器完整代码
- 本地音乐扫描、在线歌单、歌词同步播放全功能
- 鸿蒙分布式音乐跨设备流转效果展示
- 服务卡片快捷播放控制效果
- 多设备适配与后台播放功能
- 自定义歌单与收藏管理功能
- 播放历史记录与歌词同步展示
- 华为账号 + 邮箱双认证用户管理
