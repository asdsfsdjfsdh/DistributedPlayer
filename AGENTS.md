# 鸿蒙悦音 — 分布式音乐播放器

## 项目概述

本项目是前后端分离架构：

**前端：鸿蒙 App** (`liyang/`)
- HarmonyOS (OpenHarmony) application, bundle `com.example.distributedplayer`, target SDK 26.
- Language: **ArkTS** (`.ets` files) — TypeScript-like but HarmonyOS-specific; do not treat as standard TypeScript.
- Config files use **JSON5** format (supports comments, trailing commas).

**后端：Spring Boot 服务** (`backend/`)
- Java 17 + Spring Boot 3.x + MyBatis-Plus + MySQL 8.0
- Security: Spring Security + JWT
- 后台管理页面: Thymeleaf + Bootstrap 5
- API文档: Knife4j (Swagger)

## 代码规范

按领域拆分，通过 `@` 引用：

- `@.opencode/rules/git.md` — Git 提交规范（中文 commit、自动提交、计划同步）
- `@.opencode/rules/harmony-app.md` — 鸿蒙 App 规范（Model 设计、DB 架构、注释、Lint）
- `@.opencode/rules/backend.md` — 后端规范（DB 编码、JWT 架构、代码风格）

## 模块结构

### 前端 `liyang/`
- Source: `liyang/src/main/ets/`
- Pages: `pages/Index.ets` — main entry page
- Resources: `liyang/src/main/resources/` (strings, media, profiles).
- App-level config: `AppScope/app.json5`, module config: `liyang/src/main/module.json5`.

### 后端 `backend/`
- Source: `backend/src/main/java/com/distributedplayer/`
- Resources: `backend/src/main/resources/`
  - `application.yml` — 主配置
  - `db/migration/` — Flyway 数据库迁移
  - `templates/admin/` — Thymeleaf 后台页面

## 测试

### 鸿蒙 App
- **Local unit tests**: `liyang/src/test/` — uses `@ohos/hypium` (`describe`/`it`/`expect`).
- **Device integration tests**: `liyang/src/ohosTest/` — runs on device/emulator.
- Tests are registered via `List.test.ets` files.

### 后端
- **JUnit 5 + Mockito**: `backend/src/test/` — 单元测试与集成测试
- **接口测试**: 启动后通过 Knife4j 页面 `http://localhost:8080/doc.html` 手动调试

## 项目长期规划

CRITICAL: 在开始任何新 session 或实现功能前，先读取项目实现计划：

CRITICAL: 每个阶段功能实现完成后，必须及时更新对应的计划文件，将该阶段中已完成的项标记为 `[x]`。如果实现过程中发现计划需要调整（如新增/删除/修改功能点），必须同步更新计划文件，确保计划始终反映项目真实状态。

- `@docs/implementation-plan.md` — 鸿蒙 App 实现计划
- `@docs/backend-plan.md` — 后端服务实现计划

两个计划分别包含各自的技术架构、数据库设计、目录结构和分阶段实现计划。按照计划中的阶段顺序逐步实现，每个阶段完成后再进入下一阶段。

CRITICAL: `docs/implementation-plan.md`、`docs/backend-plan.md`、`opencode.json`、`AGENTS.md` 四个文件必须纳入 git 版本管理，保证团队协作时计划同步。
