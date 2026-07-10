# 鸿蒙悦音 - 后端服务 实现计划

## 项目概述
为鸿蒙悦音音乐播放器提供后端 API 服务与后台管理界面。负责用户认证、在线歌曲管理、歌单/收藏/播放历史的数据持久化与同步。

- **技术栈**: Java 17 + Spring Boot 3.x + MyBatis-Plus + MySQL 8.0
- **安全**: Spring Security + JWT
- **后台页面**: Thymeleaf + Bootstrap 5
- **API文档**: Knife4j (Swagger)
- **构建工具**: Maven

---

## 整体架构

```
┌─────────────────────────────────────────────┐
│           HarmonyOS App (liyang)             │
│  本地DB: 离线缓存 + 本地歌曲 + cloudSwitch    │
│  NetworkService → HTTP REST API 调用         │
└──────────────────┬──────────────────────────┘
                   │ HTTPS + JWT
┌──────────────────▼──────────────────────────┐
│           Backend (Spring Boot)              │
│  ┌─────────┐ ┌──────────┐ ┌──────────────┐ │
│  │ api/    │ │ admin/   │ │  Service     │ │
│  │ REST    │ │ 管理页面  │ │  业务逻辑     │ │
│  └────┬────┘ └──┬───────┘ └──────┬───────┘ │
│       └─────────┴────────────────┘          │
└────────────────────┬────────────────────────┘
                     │
┌────────────────────▼────────────────────────┐
│              MySQL 8.0                      │
│  t_user | t_song | t_playlist |            │
│  t_playlist_song | t_favorite |            │
│  t_play_history | t_admin                   │
└─────────────────────────────────────────────┘
```

---

## 目录结构

```
backend/
├── pom.xml                                     # Maven 依赖配置（Spring Boot 3.2.5 / MyBatis-Plus 3.5.6 / jjwt 0.12.5）
├── src/
│   ├── main/java/com/distributedplayer/
│   │   ├── DistributedPlayerApplication.java   # Spring Boot 启动入口
│   │   │
│   │   ├── config/                             # 配置类
│   │   │   ├── SecurityConfig.java             # Spring Security + JWT 双 FilterChain 配置（API链STATELESS / Admin链Cookie+CSRF）
│   │   │   ├── CorsConfig.java                 # CORS 跨域配置，放行所有来源
│   │   │   ├── SwaggerConfig.java              # Knife4j / SpringDoc OpenAPI 文档配置
│   │   │   ├── AdminAuthInterceptor.java       # 后台管理 Cookie JWT 校验拦截器
│   │   │   ├── WebMvcConfig.java               # MVC 配置（注册 AdminAuthInterceptor）
│   │   │   └── MyBatisPlusConfig.java          # MyBatis-Plus 分页插件配置
│   │   │
│   │   ├── controller/                         # 控制器层
│   │   │   ├── api/                            # REST API（供鸿蒙App调用，/api/**）
│   │   │   │   ├── AuthController.java         # 注册/登录/华为授权 → POST /api/auth/*
│   │   │   │   ├── UserController.java         # 用户资料查询/更新 → GET|PUT /api/user/profile
│   │   │   │   ├── SongController.java         # 歌曲列表/详情/歌词/封面/流媒体/下载/元数据 → /api/songs/*
│   │   │   │   ├── PlaylistController.java     # 歌单CRUD + 添加/移除歌曲 + 归属校验 → /api/playlists/*
│   │   │   │   ├── FavoriteController.java     # 收藏列表/添加/取消(幂等) → /api/favorites/*
│   │   │   │   ├── HistoryController.java      # 播放历史记录/分页 → /api/history/*
│   │   │   │   ├── CommentController.java      # 评论分页/发表/删除 → /api/comments/*
│   │   │   │   ├── SearchController.java       # 统一搜索(歌曲/歌手/歌单/用户四类) → /api/search
│   │   │   │   ├── FollowController.java       # 关注/取关/关注列表/粉丝列表 → /api/user/follow/*
│   │   │   │   ├── RankingController.java      # 排行榜列表/榜单项 → /api/rankings/*
│   │   │   │   ├── PublicPlaylistController.java # 公开歌单浏览(无需认证) → /api/public/playlists
│   │   │   │   ├── PublicSongController.java   # 推荐歌曲/随机歌曲(无需认证) → /api/public/songs/*
│   │   │   │   └── PlaybackStateController.java # 跨设备播放状态上报与查询 → /api/playback/state
│   │   │   │
│   │   │   └── admin/                          # 后台管理控制器（Thymeleaf SSR，/admin/**）
│   │   │       ├── AdminAuthController.java    # 管理员登录/登出 → GET|POST /admin/login
│   │   │       ├── AdminDashboardController.java # 仪表盘统计(用户/歌曲/歌单/今日活跃)
│   │   │       ├── AdminUserController.java    # 用户列表 + 封禁/解封
│   │   │       ├── AdminSongController.java    # 歌曲列表 + 添加/编辑/删除
│   │   │       └── AdminPlaylistController.java # 歌单列表 + 上架/下架
│   │   │
│   │   ├── model/                              # 数据模型
│   │   │   ├── entity/                         # 数据库实体（@TableName 映射 MyBatis-Plus）
│   │   │   │   ├── User.java                   # t_user — 用户（邮箱/华为双认证，头像，等级，主题，状态）
│   │   │   │   ├── Song.java                   # t_song — 在线歌曲元数据
│   │   │   │   ├── Playlist.java               # t_playlist — 歌单（公共/私有，type字段区分）
│   │   │   │   ├── PlaylistSong.java           # t_playlist_song — 歌单歌曲关联（复合主键）
│   │   │   │   ├── PlaylistFavorite.java       # t_playlist_favorite — 歌单收藏记录
│   │   │   │   ├── Favorite.java               # t_favorite — 歌曲收藏记录（复合主键）
│   │   │   │   ├── PlayHistory.java            # t_play_history — 播放历史
│   │   │   │   ├── Comment.java               # t_comment — 多态评论（targetType=0歌单 1单曲）
│   │   │   │   ├── Follow.java                 # t_follow — 关注关系（follower→followee）
│   │   │   │   ├── Admin.java                  # t_admin — 管理员账号
│   │   │   │   ├── Ranking.java                # t_ranking — 排行榜定义
│   │   │   │   ├── RankingItem.java            # t_ranking_item — 排行榜歌曲项
│   │   │   │   └── PlaybackSession.java        # t_playback_session — 跨设备播放会话
│   │   │   │
│   │   │   ├── dto/                            # 请求/响应传输对象
│   │   │   │   ├── LoginRequest.java           # 登录请求（email + password）
│   │   │   │   ├── RegisterRequest.java        # 注册请求（email + password + nickname）
│   │   │   │   ├── LoginResponse.java          # 登录响应（token + userId + nickname）
│   │   │   │   ├── CreatePlaylistRequest.java  # 创建歌单请求
│   │   │   │   ├── CreateCommentRequest.java   # 发表评论请求
│   │   │   │   ├── RecordHistoryRequest.java   # 记录播放历史请求
│   │   │   │   └── PlaybackStateRequest.java   # 播放状态上报请求
│   │   │   │
│   │   │   └── vo/                             # 视图对象（API响应拼装）
│   │   │       ├── CommentVO.java              # 评论视图（含nickname/avatarUrl/isMine）
│   │   │       ├── SongListItemVO.java         # 歌曲列表项（精简字段）
│   │   │       ├── SongSearchVO.java           # 搜索结果歌曲VO
│   │   │       ├── SongMetaVO.java             # 歌曲元数据VO（fileSize/coverUrl/durationMs）
│   │   │       ├── PlaylistSearchVO.java       # 搜索结果歌单VO
│   │   │       ├── PublicPlaylistItemVO.java   # 公开歌单项VO
│   │   │       └── UserSearchVO.java           # 搜索结果用户VO（含isFollowing）
│   │   │
│   │   ├── service/                            # 业务逻辑层
│   │   │   ├── UserService.java                # 用户注册/登录/密码验证/资料更新/等级计算
│   │   │   ├── SongService.java                # 歌曲查询/歌词读取/封面缓存/音频文件定位/流媒体/元数据
│   │   │   ├── PlaylistService.java            # 歌单CRUD/歌曲管理/归属校验/
│   │   │   ├── FavoriteService.java            # 收藏/取消收藏(幂等)/分页查询
│   │   │   ├── HistoryService.java             # 播放历史记录/分页查询
│   │   │   ├── CommentService.java 正在生成# 评论列表/发表(500字限制)/删除(本人或管理员)/VO拼装
│   │   │   ├── FollowService.java              # 关注/取关/互关判断/关注列表/粉丝列表
│   │   │   ├── AdminService.java               # 管理员登录/仪表盘统计/用户封禁/歌曲管理/歌单上下架
│   │   │   ├── RankingService.java             # 排行榜数据刷新/查询
│   │   │   └── SongDataInitializer.java        # 首次启动种子数据初始化（自动扫描audio目录）
│   │   │
│   │   ├── repository/                         # 数据访问层（MyBatis-Plus BaseMapper）
│   │   │   ├── UserMapper.java                 # t_user 表操作
│   │   │   ├── SongMapper.java                 # t_song 表操作
│   │   │   ├── PlaylistMapper.java             # t_playlist 表操作
│   │   │   ├── PlaylistSongMapper.java         # t_playlist_song 表操作
│   │   │   ├── PlaylistFavoriteMapper.java     # t_playlist_favorite 表操作
│   │   │   ├── FavoriteMapper.java             # t_favorite 表操作
│   │   │   ├── PlayHistoryMapper.java          # t_play_history 表操作
│   │   │   ├── CommentMapper.java              # t_comment 表操作
│   │   │   ├── FollowMapper.java               # t_follow 表操作
│   │   │   ├── AdminMapper.java                # t_admin 表操作
│   │   │   ├── RankingMapper.java              # t_ranking 表操作
│   │   │   ├── RankingItemMapper.java          # t_ranking_item 表操作
│   │   │   └── PlaybackSessionMapper.java      # t_playback_session 表操作
│   │   │
│   │   ├── security/                           # 安全模块
│   │   │   ├── JwtTokenProvider.java           # JWT 生成/验证/解析（用户Token 24h + 管理员Token）
│   │   │   ├── JwtAuthenticationFilter.java    # 请求JWT拦截器（从Authorization Header提取并验证）
│   │   │   ├── UserDetailsServiceImpl.java     # Spring Security 用户信息加载
│   │   │   └── UserDetailsImpl.java            # 用户详情实现
│   │   │
│   │   ├── common/                             # 通用模块
│   │   │   ├── Result.java                     # 统一响应封装 { code, message, data }
│   │   │   ├── ResultCode.java                 # 响应状态码枚举（200/1001-1006/2001-2006/3001-3003）
│   │   │   └── GlobalExceptionHandler.java     # 全局异常处理（参数校验/业务异常/系统异常）
│   │   │
│   │   ├── scheduler/                          # 定时任务
│   │   │   └── RankingScheduler.java           # 排行榜定时刷新（@Scheduled）
│   │   │
│   │   └── util/                               # 工具类
│   │       └── AudioDurationUtil.java          # 音频文件时长解析工具
│   │
│   └── main/resources/
│       ├── application.yml                     # 主配置（端口8088 / MySQL / JWT / Flyway / Knife4j）
│       ├── db/migration/                       # Flyway 数据库迁移脚本（按版本号顺序执行）
│       │   ├── V1__init.sql                    # 初始建表（7张表）+ 歌曲种子(51首) + 歌单种子(3个) + 管理员种子
│       │   ├── V2__audio_filepath.sql          # 歌曲表新增 file_path 字段
│       │   ├── V3__ogg_to_mp3.sql              # 音频格式从ogg迁移为mp3扩展名
│       │   ├── V4__playlist_favorite.sql       # 歌单收藏表 + playlist表类型字段
│       │   ├── V5__sync_favorites_to_playlist.sql # 收藏同步到默认歌单
│       │   ├── V6__ranking.sql                 # 排行榜表 + 榜单数据
│       │   ├── V7__follow.sql                  # 关注表
│       │   ├── V8__comment.sql                 # 评论表（多态target_type/target_id）
│       │   ├── V9__test_seed.sql               # 测试种子（8个虚拟用户+头像+115条评论）
│       │   └── V10__playback_session.sql       # 跨设备播放会话表
│       │
│       ├── templates/                          # Thymeleaf 后台页面模板
│       │   ├── admin/
│       │   │   ├── login.html                  # 管理员登录页（邮箱/密码表单 + CSRF）
│       │   │   ├── index.html                  # 仪表盘（统计卡片：用户数/歌曲数/歌单数/今日活跃）
│       │   │   ├── users.html                  # 用户管理（列表/封禁/解封）
│       │   │   ├── songs.html                  # 歌曲管理（列表/添加/编辑/删除）
│       │   │   └── playlists.html              # 歌单管理（列表/上架/下架）
│       │   └── fragments/
│       │       └── admin-layout.html           # 公共布局片段（head/sidebar/topbar/scripts）
│       │
│       └── static/admin/css/
│           └── admin.css                       # 后台管理样式（深色主题）
```

---

## REST API 设计

### 认证模块 `/api/auth`

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/auth/register` | 邮箱注册 |
| POST | `/api/auth/login` | 邮箱登录，返回JWT |
| POST | `/api/auth/huawei` | 华为账号授权登录 |

### 用户模块 `/api/user`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/user/profile` | 获取当前用户资料 |
| PUT | `/api/user/profile` | 更新用户资料 |

### 歌曲模块 `/api/songs`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/songs` | 歌曲列表（分页/搜索） |
| GET | `/api/songs/{id}` | 歌曲详情 |
| GET | `/api/songs/{id}/lyrics` | 歌词内容 |

### 歌单模块 `/api/playlists`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/playlists` | 歌单列表 |
| GET | `/api/playlists/{id}` | 歌单详情（含歌曲） |
| POST | `/api/playlists` | 创建歌单 |
| PUT | `/api/playlists/{id}` | 编辑歌单 |
| DELETE | `/api/playlists/{id}` | 删除歌单 |
| POST | `/api/playlists/{id}/songs` | 向歌单添加歌曲 |
| DELETE | `/api/playlists/{id}/songs/{songId}` | 从歌单移除歌曲 |

### 收藏模块 `/api/favorites`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/favorites` | 收藏列表 |
| POST | `/api/favorites` | 添加收藏 |
| DELETE | `/api/favorites/{songId}` | 取消收藏 |

### 播放历史 `/api/history`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/history` | 播放历史列表 |
| POST | `/api/history` | 记录播放 |

### 播放状态同步 `/api/playback`

| 方法 | 路径 | 说明 |
|---|---|---|
| PUT | `/api/playback/state` | 上报当前设备播放状态 |
| GET | `/api/playback/state` | 查询同账号其他设备播放状态 |

### 统一响应格式

```json
{
  "code": 200,
  "message": "success",
  "data": {}
}
```

---

## MySQL 数据库设计

### t_user — 用户表
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | BIGINT | 自增主键 |
| openid | VARCHAR(128) | 华为账号OpenID，unique |
| email | VARCHAR(255) | 邮箱，unique |
| password | VARCHAR(255) | 密码哈希 (BCrypt) |
| auth_type | TINYINT | 0=华为 1=邮箱 |
| nickname | VARCHAR(100) | 昵称 |
| avatar_url | VARCHAR(500) | 头像URL |
| theme | TINYINT | 主题偏好 0=默认 1=深色 |
| status | TINYINT | 0=正常 1=封禁 |
| created_at | DATETIME | 创建时间 |
| updated_at | DATETIME | 更新时间 |

### t_song — 在线歌曲表
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | BIGINT | 自增主键 |
| song_id | VARCHAR(128) | 在线歌曲唯一ID，unique |
| title | VARCHAR(255) | 歌名 |
| artist | VARCHAR(255) | 歌手 |
| album | VARCHAR(255) | 专辑 |
| duration | INT | 时长（秒） |
| cover_url | VARCHAR(500) | 封面URL |
| lyrics_url | VARCHAR(500) | 歌词文件URL |
| play_url | VARCHAR(500) | 播放地址 |
| status | TINYINT | 0=正常 1=下架 |
| created_at | DATETIME | 创建时间 |

### t_playlist — 歌单表
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | BIGINT | 自增主键 |
| name | VARCHAR(100) | 歌单名称 |
| cover_url | VARCHAR(500) | 封面图 |
| description | VARCHAR(500) | 歌单简介 |
| user_id | BIGINT | 创建者 FK→t_user |
| status | TINYINT | 0=正常 1=下架 |
| created_at | DATETIME | 创建时间 |
| updated_at | DATETIME | 更新时间 |

### t_playlist_song — 歌单歌曲关联表
| 字段 | 类型 | 说明 |
|---|---|---|
| playlist_id (PK) | BIGINT | FK→t_playlist |
| song_id (PK) | BIGINT | FK→t_song |
| sort_order | INT | 排序序号 |
| added_at | DATETIME | 添加时间 |

### t_favorite — 收藏表
| 字段 | 类型 | 说明 |
|---|---|---|
| user_id (PK) | BIGINT | FK→t_user |
| song_id (PK) | BIGINT | FK→t_song |
| created_at | DATETIME | 收藏时间 |

### t_play_history — 播放历史表
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | BIGINT | 自增主键 |
| user_id | BIGINT | FK→t_user |
| song_id | BIGINT | FK→t_song |
| progress | INT | 播放进度（秒） |
| played_at | DATETIME | 播放时间 |

### t_admin — 管理员表
| 字段 | 类型 | 说明 |
|---|---|---|
| id (PK) | BIGINT | 自增主键 |
| username | VARCHAR(50) | 管理员账号，unique |
| password | VARCHAR(255) | 密码哈希 (BCrypt) |
| created_at | DATETIME | 创建时间 |

---

## 后台管理页面

| 页面 | 路径 | 说明 |
|---|---|---|
| 管理员登录 | `/admin/login` | 独立管理员登录页 |
| 仪表盘 | `/admin/index` | 用户/歌曲/歌单统计、今日活跃 |
| 用户管理 | `/admin/users` | 用户列表、封禁/解封、查看详情 |
| 歌曲管理 | `/admin/songs` | 歌曲列表、添加/编辑/删除、歌词管理 |
| 歌单管理 | `/admin/playlists` | 歌单列表、审核/下架 |

---

## 与鸿蒙 App 的数据职责划分

| 存储位置 | 职责 |
|---|---|
| **后端 MySQL** | 用户主数据、密码、在线歌曲元数据、歌单/收藏/历史主数据 |
| **HarmonyOS 本地 DB** | 本地扫描歌曲（source=0）、云端数据的离线缓存副本、用户偏好设置 |
| **HarmonyOS cloudSwitch** | playlist / favorite / history 离线副本的多设备同步 |

> App 端不再在本地存储 `user_profile`。用户身份由后端 JWT 鉴定，所有用户操作走后端 API。

---

## 实现阶段

### 第一阶段：基础骨架
- [x] Maven 项目初始化（pom.xml + 目录结构）
  - 依赖：Spring Boot 3.x / MyBatis-Plus / Spring Security / jjwt / MySQL / Flyway / Knife4j / Lombok
- [x] application.yml 配置（MySQL / 端口 8080 / JWT 密钥 / CORS）
- [x] 数据库建表脚本（V1__init.sql — Flyway 迁移，沿用 sql/init.sql 表结构）
- [x] 实体类定义：User.java / Admin.java（@TableName 映射，Lombok @Data）
- [x] MyBatis-Plus Mapper 接口（UserMapper / AdminMapper，继承 BaseMapper）
- [x] Spring Security + JWT 基础配置（SecurityConfig / CorsConfig）
- [x] 统一响应封装（Result / ResultCode / GlobalExceptionHandler）

### 第二阶段：认证与用户
- [x] AuthController（`/api/auth/register` / `/api/auth/login` / `/api/auth/huawei`）
  - register：email + password + nickname → BCrypt 加密 → 插入 t_user → 返回 JWT
  - login：email + password → 验证 → 返回 JWT + 用户信息
  - huawei：openid → 查已有用户，不存在则自动注册（auth_type=0） → 返回 JWT
- [x] UserService（用户注册、密码验证、JWT 签发、获取/更新当前用户）
- [x] JwtTokenProvider + JwtAuthenticationFilter
  - Token 有效期：24小时，存储在 `Authorization: Bearer <token>` Header
  - Payload 包含：userId、email
- [x] UserController（`/api/user/profile` GET/PUT，需 JWT 认证）

### 第三阶段：核心业务 API
- [x] SongController（歌曲列表分页+搜索、详情、歌词）
- [x] PlaylistController（歌单CRUD、添加/移除歌曲、归属校验）
- [x] FavoriteController（收藏/取消收藏，幂等处理）
- [x] HistoryController（播放历史记录/分页查询）
- [x] 实体类：Song / Playlist / PlaylistSong / Favorite / PlayHistory
- [x] Mapper：SongMapper / PlaylistMapper / PlaylistSongMapper / FavoriteMapper / PlayHistoryMapper
- [x] Service：SongService / PlaylistService / FavoriteService / HistoryService
- [x] DTO：CreatePlaylistRequest / RecordHistoryRequest
- [x] ResultCode 新增业务错误码（2001-2006）
- [x] SecurityConfig 放行 GET /api/songs（未登录可浏览歌曲）
- [x] **缓存支持** — SongController 新增 GET /api/songs/{id}/meta 元数据查询接口（SongMetaVO + SongService.getMeta）
- [x] **缓存支持** — /lyrics 端点语义修正为返回 LRC 文本内容（兼容本地文件读取与远端 URL 占位）

### 第四阶段：后台管理页面

> 架构：传统 Thymeleaf 服务端渲染（非 SPA）+ Cookie JWT 管理员认证。
> `/admin/**` 使用独立的 `SecurityFilterChain`（@Order(1)），启用 CSRF（`CookieCsrfTokenRepository`），
> 认证由 `AdminAuthInterceptor` 读取 `admin_token` Cookie 校验（role=admin）。API 链保持 STATELESS 不受影响。

- [x] JwtTokenProvider 增加 `generateAdminToken` / `getRoleFromToken` / `getUsernameFromToken`
- [x] ResultCode 增加管理员错误码（3001 不存在 / 3002 密码错误 / 3003 无权限）
- [x] SecurityConfig 拆分双 FilterChain：`/admin/**` 独立链（permitAll + CSRF），API 链维持原状
- [x] AdminAuthInterceptor + WebMvcConfig（Cookie JWT 校验，排除 login/logout/静态资源）
- [x] AdminService（登录验证、仪表盘统计聚合、用户封禁、歌曲 CRUD、歌单上下架）
- [x] 控制器按功能拆分（与 `controller/api/` 一致）：
  - AdminAuthController（GET/POST `/admin/login`、GET `/admin/logout`）
  - AdminDashboardController（`/admin` 重定向、`/admin/index` 统计卡片）
  - AdminUserController（`/admin/users` 列表 + 封禁/解封）
  - AdminSongController（`/admin/songs` 列表 + 添加/编辑/删除）
  - AdminPlaylistController（`/admin/playlists` 列表 + 上架/下架）
- [x] Thymeleaf 模板：`fragments/admin-layout.html`（head/sidebar/topbar/scripts 片段）
  + `admin/login|index|users|songs|playlists.html`
- [x] 静态资源：`static/admin/css/admin.css`（映射 `/admin/css/admin.css`，由 admin 链放行）

> 登录凭证：`admin` / `123456`（V1__init.sql 种子 BCrypt hash 实际对应 `123456`）。
> CSRF：Thymeleaf `th:action` 表单经 Spring `CsrfRequestDataValueProcessor` 自动注入 `_csrf` 隐藏域，无需额外依赖，已实测通过。

### 第五阶段：联调与优化
- [ ] 与鸿蒙 App API 联调
- [ ] 分页查询优化
- [ ] 异常边界处理
- [ ] API 文档完善
