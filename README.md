# 🎵 鸿蒙悦音 — 分布式音乐播放器

基于 HarmonyOS 的一站式音乐播放应用，支持本地音乐扫描、在线歌单推荐、评论互动、歌曲下载、后台播放等核心能力，依托鸿蒙分布式能力实现多设备无缝音乐流转。

---

## 技术架构

```
┌─────────────────────────────────────────┐
│        HarmonyOS App (ArkTS)            │
│  AVPlayer · Navigation · RelationalStore │
│          NetworkService (HTTP)          │
└──────────────────┬──────────────────────┘
                   │ REST API + JWT
┌──────────────────▼──────────────────────┐
│      Spring Boot 3.2 Backend            │
│  Spring Security · MyBatis-Plus · Flyway│
│     Thymeleaf Admin · Knife4j API       │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│            MySQL 8.0                    │
└─────────────────────────────────────────┘
```

## 技术栈

| 层 | 技术 |
|----|------|
| **前端** | HarmonyOS ArkTS / `@ohos.multimedia.media` AVPlayer / RelationalStore / cloudSwitch |
| **后端** | Java 17 / Spring Boot 3.2.5 / MyBatis-Plus 3.5 / JWT 0.12 |
| **数据库** | MySQL 8.0 / Flyway 迁移 / Redis（缓存可选） |
| **后台管理** | Thymeleaf + Bootstrap 5 |
| **API 文档** | Knife4j (Swagger) |

## 功能特性

### 已完成

| 模块 | 功能 |
|------|------|
| **音乐播放** | AVPlayer 播放控制 / 倍速播放 0.5x~2.0x / 播放列表 / 自动切歌 |
| **本地音乐** | 文件系统扫描（MP3/FLAC/WAV/AAC 等 10 种格式）/ 歌曲下载到本地 |
| **在线歌单** | 三种歌单体系（公共/自建/收藏）/ CRUD / 添加到歌单 |
| **搜索** | 多类型搜索（歌曲/歌手/歌单/用户）/ 搜索结果一键关注/取关 |
| **收藏系统** | 歌曲收藏/取消收藏 / 歌单收藏/取消收藏 |
| **评论系统** | 歌单+单曲评论 / 发表/分页/删除自己的评论 / 精彩评论置顶 |
| **用户系统** | 邮箱注册/登录 / 华为账号授权 / JWT 鉴权 / 个人资料编辑 |
| **排行榜** | 后端定时刷新 / 榜单 API |
| **关注系统** | 关注/取消关注 / 关注列表 / 粉丝列表 |
| **等级系统** | 听歌时长阶梯等级 / LevelPage |
| **播放历史** | 播放记录上报 / 历史列表 / 私人漫游（播放最近听的十首歌） |
| **缓存机制** | 封面磁盘缓存 / 在线音频影子下载（Range 分块+断点续传） / 歌词缓存 / 一键清理 |
| **后台播放** | AVSession + 通知栏常驻控制 / 锁屏信息展示 |
| **后台管理** | 仪表盘 / 用户封禁/解封 / 歌曲管理 / 歌单上下架 |

### 待完成（P2）

- 分布式流转（设备发现 + ContinuationManager）
- 服务卡片（FormExtensionAbility 桌面快捷控制）
- 多设备适配优化

## 项目结构

```
DistributedPlayer/
├── liyang/                          # 鸿蒙 App（ArkTS）
│   ├── src/main/ets/
│   │   ├── common/                  # 全局配置 / Mock 数据
│   │   ├── model/                   # Song / Playlist / Favorite / DownloadTask
│   │   ├── database/                # DatabaseHelper
│   │   ├── service/                 # AudioService / NetworkService / FileScanService / DownloadService / CacheService
│   │   ├── viewmodel/               # PlayerViewModel
│   │   ├── components/              # TabNavBar / MiniPlayerBar / SongActionSheet / PlaylistItem ...
│   │   └── pages/                   # Index / MainPage / PlayerPage / PlaylistPage / SearchPage / LocalMusicPage ...
│   └── src/main/resources/          # 资源文件（图标 / 字符串 / 配置）
│
├── backend/                         # Spring Boot 后端
│   ├── src/main/java/com/distributedplayer/
│   │   ├── config/                  # SecurityConfig / CorsConfig / SwaggerConfig
│   │   ├── controller/api/          # REST API 控制器
│   │   ├── controller/admin/        # 后台管理控制器
│   │   ├── model/entity/            # 数据库实体
│   │   ├── model/dto/vo/            # 请求/响应传输对象
│   │   ├── service/                 # 业务逻辑层
│   │   ├── repository/              # MyBatis-Plus Mapper
│   │   ├── security/                # JWT 生成/验证/拦截
│   │   └── common/                  # Result / ResultCode / GlobalExceptionHandler
│   ├── src/main/resources/
│   │   ├── db/migration/            # Flyway 数据库迁移（V1~V9）
│   │   ├── templates/admin/         # Thymeleaf 后台页面
│   │   └── application.yml          # 主配置
│   └── pom.xml
│
├── docs/
│   ├── implementation-plan.md       # App 实现计划
│   └── backend-plan.md              # 后端实现计划
│
└── .opencode/                       # 代码规范配置
```

## 数据库设计

### 后端 MySQL（8 张表）

| 表 | 说明 |
|----|------|
| `t_user` | 用户（邮箱/华为双认证，头像，等级，状态） |
| `t_song` | 在线歌曲元数据 |
| `t_playlist` | 歌单（公共/私有，收藏/自建） |
| `t_playlist_song` | 歌单-歌曲关联 |
| `t_favorite` | 收藏记录 |
| `t_play_history` | 播放历史 |
| `t_comment` | 评论（多态 target：歌单/单曲） |
| `t_admin` | 管理员 |

### App 本地 DB（5 张表）

| 表 | 说明 | 云同步 |
|----|------|--------|
| `song` | 本地歌曲元数据（扫描+下载） | 否 |
| `playlist` | 歌单离线缓存 | 是 |
| `playlist_song` | 歌单关联 | 是 |
| `favorite` | 收藏记录 | 是 |
| `play_history` | 播放历史 | 是 |

## 快速开始

### 后端

```bash
cd backend

# 1. 创建 MySQL 数据库
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS distributed_player DEFAULT CHARSET utf8mb4"

# 2. 修改 application.yml 中的数据库连接信息
# spring.datasource.url / username / password

# 3. 启动（Flyway 自动建表）
mvn spring-boot:run

# 4. 访问 API 文档
# http://localhost:8088/doc.html

# 5. 后台管理
# http://localhost:8088/admin/login
# 管理员: admin / 123456
```

### 前端（鸿蒙 App）

```bash
# 1. 用 DevEco Studio 打开 liyang/ 目录
# 2. 修改 AppConfig 中的 API 地址指向后端服务
#    liyang/src/main/resources/base/profile/app_config.json → apiBaseUrl
# 3. 构建 → 运行到模拟器或真机
```

### 测试账号

| 账号 | 密码 | 说明 |
|------|------|------|
| `admin` | `123456` | 后台管理员 |
| 虚拟用户 (8个) | `123456` | 用于评论/互动测试 |

## REST API 概览

| 模块 | 基础路径 |
|------|----------|
| 认证 | `/api/auth` |
| 用户 | `/api/user` |
| 歌曲 | `/api/songs` |
| 歌单 | `/api/playlists` |
| 收藏 | `/api/favorites` |
| 历史 | `/api/history` |
| 评论 | `/api/comments` |
| 搜索 | `/api/search` |
| 榜单 | `/api/rankings` |
| 推荐 | `/api/public/songs/recommend` |

统一响应格式：
```json
{
  "code": 200,
  "message": "success",
  "data": {}
}
```

## License

MIT
