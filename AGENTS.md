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

## 实战教训（2026-07-06 Session 总结）

### 1. 先给方案再写代码，避免返工
- 复杂 UI 改动（如「我的」页面、侧边栏），先给出 ASCII 布局方案 + 文件改动计划，用户确认后再实施
- 跳过方案直接写代码 → 至少 3 轮返工（导航栏位置反复调整了 4 次）

### 2. 理解框架的布局模型再动手
- HarmonyOS `Navigation` 组件自带安全区处理，`.hideTitleBar(true)` 不会完全移除标题栏空间（模拟器差异大）
- `AppStorage.get('statusBarHeight')` 返回的是 **px** 不是 vp，需要 `px2vp()` 转换
- `Stack` + `hitTestBehavior(Transparent)` 是固定导航栏浮于渐变之上的正确方案

### 3. 视觉细节必须第一遍就走对
- 按钮：图标大小 vs 文字比例、填充色 vs 描边、间距 → 本次改了 4 轮
- SVG 图标：统 2px 描边 + `stroke-linecap="round"` + `stroke-linejoin="round"` → 被要求重绘 3 次
- 统计文字分隔符：`|` vs 空格 → 一字之差被指正
- 深色主题图标用暖白 `#E6D5C0` 而非纯白 `#FFFFFF`，柔和通透

### 4. 组件尽早拆分，别等文件涨到 1200 行
- `TabNavBar` 消除 4 个 tab 各 20 行重复代码
- `HomeTab` / `ProfileTab` / `DrawerPanel` 各 ~200-300 行，独立可维护
- **规则**：单个文件超过 400 行或包含 3 个以上独立 UI 区域，立即考虑拆组件

### 5. 计划文件不能变成设计稿仓库
- ASCII 设计图、具体字号/颜色在代码实现后就是冗余信息
- 计划文件只保留：架构 / 数据库 / 阶段进度 / 文件清单
- 设计规范应在代码中体现，不在计划文件中重复

### 6. 随手 git commit，别攒到最后
- 本次会话最后才 commit，积累了 35 个文件的变更
- 每个独立功能完成后立即 commit（如：首页 UI 完成 → commit，抽屉完成 → commit）
