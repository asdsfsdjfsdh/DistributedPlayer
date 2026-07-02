# 后端代码规范

## 构建命令

- `mvn clean compile` — 编译
- `mvn spring-boot:run` — 启动后端（需先启动 MySQL）
- `mvn test` — 运行单元测试  
- `mvn package -DskipTests` — 打包 JAR

## 目录结构

```
backend/
└── src/main/java/com/distributedplayer/
    ├── DistributedPlayerApplication.java   # Spring Boot 启动入口
    ├── config/                             # SecurityConfig / CorsConfig / SwaggerConfig
    ├── controller/api/                     # REST API 控制器（供鸿蒙 App 调用）
    ├── controller/admin/                   # 后台管理页面控制器
    ├── model/entity/                       # 数据库实体
    ├── model/dto/                          # 请求/响应传输对象
    ├── service/                            # 业务逻辑层
    ├── repository/                         # MyBatis-Plus Mapper
    ├── security/                           # JwtTokenProvider / JwtAuthenticationFilter
    ├── common/                             # Result / ResultCode / GlobalExceptionHandler
    └── util/                               # 工具类
```

## 数据库编码规范

CRITICAL: 所有 SQL 文件必须保障中文注释不出现乱码：

- SQL 文件开头必须包含 `SET NAMES utf8mb4`
- 手动执行 SQL 时必须加 `--default-character-set=utf8mb4` 参数
  - 正确：`mysql -u root -p --default-character-set=utf8mb4 < file.sql`
  - 错误：`mysql -u root -p < file.sql`
- 新增表或修改字段注释后，必须用 `--default-character-set=utf8mb4` 连接验证中文注释正常显示
- Flyway 迁移靠 JDBC URL 中 `characterEncoding=UTF-8` 保障编码，无需额外处理
- 数据库名：`distributed_player`，默认字符集 `utf8mb4`，排序规则 `utf8mb4_unicode_ci`

## Spring Security + JWT 架构

- 认证接口 `/api/auth/**` 全部放行，其余接口需 JWT Token
- JWT 格式：`Authorization: Bearer <token>`，有效时间 24 小时
- Payload 包含：`userId`、`email`
- 密码加密：BCrypt（`PasswordEncoder` Bean）
- 用户身份通过 `UserDetailsImpl` 在 Controller 中 `@AuthenticationPrincipal` 获取

## 后端 MySQL 数据表

| 表名 | 用途 |
|---|---|
| `t_user` | 用户表（邮箱/华为双认证） |
| `t_song` | 在线歌曲表 |
| `t_playlist` | 歌单表 |
| `t_playlist_song` | 歌单歌曲关联表 |
| `t_favorite` | 收藏表 |
| `t_play_history` | 播放历史表 |
| `t_admin` | 管理员表 |

## 代码规范

遵循阿里巴巴 Java 开发手册，标准 Java 代码风格。
