# 鸿蒙 App 代码规范

## 构建命令

- `hvigorw assembleHap` — build debug HAP
- `hvigorw assembleHap -p buildMode=release` — build release HAP
- 不要在此项目运行 `npm install`、`npm test`、`npm run build`、`gradle`、`cmake`

## 目录结构

```
liyang/src/main/ets/
├── common/          # 公共工具（AppConfig / 常量 / 工具类）
├── model/           # 数据模型
├── database/        # 数据库层
├── service/         # 服务层（AuthService / NetworkService / AudioService 等）
├── viewmodel/       # 视图模型
├── components/      # 可复用 UI 组件
├── pages/           # 页面
├── widget/          # 服务卡片
├── liyangability/   # UIAbility 入口
└── liyangbackupability/
```

## MVVM 架构规范

CRITICAL: Page 组件**禁止**持有业务状态和业务逻辑，遵循 `@Observed` ViewModel + `@ObjectLink` Component 的 MVVM 模式。

### 职责划分

| 层 | 装饰器 | 职责 | 反例 |
|---|---|---|---|
| **Page** | `@Component` | 页面布局、组件编排、持有 ViewModel | ❌ 在 Page 中定义 `onPlayClick()`、`playerBarState` 等 |
| **ViewModel** | `@Observed` | 持有状态字段 + 业务方法（`togglePlay()` 等） | ❌ 导入 UI 组件或页面路由 |
| **Component** | `@Component` + `@ObjectLink` | 纯 UI 渲染，读取 viewModel 状态，调用 viewModel 方法 | ❌ 在 Component 内部自行管理业务状态 |

### 标准模式

```typescript
// Page — 只做布局和创建 ViewModel
@State playerViewModel: PlayerViewModel = new PlayerViewModel()
// 布局中：MiniPlayerBar({ viewModel: this.playerViewModel })

// ViewModel — @Observed 持有状态 + 业务逻辑
@Observed
export class PlayerViewModel {
  barState: PlayerBarState = PlayerBarState.EMPTY
  togglePlay(): void { /* 业务逻辑 */ }
}

// Component — @ObjectLink 引用 ViewModel，纯 UI
@Component
export struct MiniPlayerBar {
  @ObjectLink viewModel: PlayerViewModel
  // 读取 viewModel.barState，调用 viewModel.togglePlay()
}
```

### 反面示例（禁止）

```typescript
// ❌ Page 中定义播放状态和点击逻辑 — 违反职责分离
@Component
struct MainPage {
  @State playerBarState: PlayerBarState = ...    // 应属于 ViewModel
  @State currentSongName: string = ''             // 应属于 ViewModel
  onPlayClick(): void { /* ... */ }              // 应属于 ViewModel
}
```

## Model 设计规范

所有数据模型必须遵循以下四层结构：

1. **接口（Interface）** — 定义对外公开的只读数据契约，命名以 `Data` 后缀结尾
2. **私有字段（Private Fields）** — 所有属性使用 `private` 字段存储，通过 `get`/`set` 访问器暴露
3. **工厂方法（Factory）** — `static create(data: Partial<T>): Model` 构造新实例
4. **序列化（Serialization）** — 必须实现以下方法：
   - `toObject(): T` — 序列化为纯数据对象
   - `fromResultSet(row): Model` — 从数据库结果集反序列化（静态方法）
   - `toValuesBucket(): Record<string, Object>` — 序列化为数据库写入格式

```typescript
// 1. 接口
export interface SongData {
  readonly id: string
  readonly title: string
}

// 2. 类 = 私有字段 + get/set
export class Song implements SongData {
  private _id: string = ''
  get id(): string { return this._id }
  set id(value: string) { this._id = value }

  // 3. 工厂方法
  static create(data: Partial<SongData>): Song { ... }

  // 4. 序列化
  toObject(): SongData { ... }
  static fromResultSet(row: Record<string, Object>): Song { ... }
  toValuesBucket(): Record<string, Object> { ... }
}
```

## 注释规范

CRITICAL: 编写代码时必须及时添加注释，注释应使用中文。

- 类、接口、枚举：必须有顶部注释说明用途
- 公共方法：必须有注释说明参数和返回值
- 复杂逻辑：关键步骤必须添加行内注释
- 私有字段：重要字段须注释其含义

## 本地数据库架构

鸿蒙 App 本地 DB（RelationalStore + cloudSwitch，仅存离线缓存与本地歌曲）：

- **建库后必须调用 `setDistributedTables()`**：注册业务数据表参与云同步
- **需申请权限**：`ohos.permission.DISTRIBUTED_DATASYNC`
- **云同步失败不阻塞应用**：降级为纯本地模式继续运行
- **同步表清单**：`playlist`, `playlist_song`, `favorite`, `play_history`
- **纯本地表**：本地歌曲元数据 `song`（source=0）
- **不在本地存储**：`user_profile`（用户身份由后端 JWT 鉴定，所有用户操作走后端 API）
- 新增表时须评估是否需要加入 `CLOUD_SYNC_TABLES`

## 应用配置管理

CRITICAL: 所有环境相关的配置（API 地址、超时时间等）**严禁硬编码**在业务代码中，必须统一通过 `$profile:` 资源配置机制管理。

### 架构

配置通过三部分协作完成，类比 Spring Boot 的 `application.yml`：

```
app_config.json ($profile)  ──►  module.json5 (metadata)  ──►  AppConfig.ets (bundleManager)  ──►  业务代码
  ↑ 纯 JSON 配置文件            ↑ 注册引用                    ↑ 同步读取 + 缓存                 ↑ 同步访问
```

### 1. 配置文件 `src/main/resources/base/profile/app_config.json`

```json
{
  "apiBaseUrl": "http://192.168.100.100:8080",
  "connectTimeout": 10000,
  "readTimeout": 10000
}
```

### 2. 在 `module.json5` 的 Ability 中注册 metadata

```json5
"abilities": [{
  "name": "LiyangAbility",
  "metadata": [
    {
      "name": "app_config",
      "resource": "$profile:app_config"
    }
  ]
}]
```

### 3. AppConfig 封装 `bundleManager.getProfileByAbilitySync()`

```typescript
import { bundleManager } from '@kit.AbilityKit'

interface AppConfigData {
  apiBaseUrl: string
  connectTimeout: number
  readTimeout: number
}

export class AppConfig {
  private static _config: AppConfigData | null = null

  /** 在 Ability.onCreate() 中调用初始化 */
  static init(): void {
    const profiles = bundleManager.getProfileByAbilitySync('liyang', 'LiyangAbility', 'app_config')
    if (profiles.length > 0) {
      this._config = JSON.parse(profiles[0]) as AppConfigData
    }
  }

  static get apiBaseUrl(): string { return this._config?.apiBaseUrl ?? '' }
  static get connectTimeout(): number { return this._config?.connectTimeout ?? 10000 }
  static get readTimeout(): number { return this._config?.readTimeout ?? 10000 }
}
```

### 4. 在 `Ability.onCreate()` 中初始化

```typescript
onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
  AppConfig.init()  // 最早时机初始化配置
}
```

### 5. 业务代码同步访问

```typescript
import { AppConfig } from '../common/AppConfig'

const url = `${AppConfig.apiBaseUrl}${path}`  // 同步读取
```

**关键特性**：
- `bundleManager.getProfileByAbilitySync()` 是**同步 API**（`@since 11`），无需异步初始化
- 配置文件是标准 JSON，放在 `resources/base/profile/` 下与 `main_pages.json` 同级
- 使用官方 `$profile:` + `bundleManager` 机制，非自定义方案
- 不同构建变体可替换不同的 profile 文件实现环境切换

## 日志规范

CRITICAL: 所有异常处理（catch 块、Promise rejection、throw 前）**必须**记录日志，严禁空 catch 或仅 toast 无日志。

### 日志方案

统一使用 `@kit.PerformanceAnalysisKit` 的 `hilog`（禁止使用 `console.error` / `console.log`）。

```typescript
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0000   // 每个文件独立常量，使用唯一值避免冲突
const TAG = 'ModuleName' // 标识当前模块，如 'NetworkService', 'AuthService'
```

### 日志级别

| 级别 | 方法 | 使用场景 |
|---|---|---|
| Error | `hilog.error(DOMAIN, TAG, ...)` | 影响用户功能的错误（网络失败、持久化失败、解析失败） |
| Warn | `hilog.warn(DOMAIN, TAG, ...)` | 降级可恢复的错误（云同步失败、登录恢复失败） |
| Info | `hilog.info(DOMAIN, TAG, ...)` | 关键流程节点（启动完成、数据库初始化完成） |

### 日志格式

```typescript
// 错误日志模板 — 使用 (err as Error).message 获取错误详情
// ❌ 禁止 JSON.stringify(err)：ArkTS 中 Error 对象不可枚举，序列化结果为 {}
hilog.error(DOMAIN, TAG, '操作描述: %{public}s', (err as Error).message)

// 带业务码的错误 — 包含 code 和 message
// BusinessError 有 .code 和 .message 属性，直接访问不用 JSON.stringify
hilog.error(DOMAIN, TAG, '操作描述, code: %{public}d, message: %{public}s', code, message)
```

### 反面示例（禁止）

```typescript
// ❌ 空 catch — 异常被完全吞掉
} catch (err) {
}

// ❌ 仅 toast 无日志 — err 详情丢失，上线后无法排查
} catch (err) {
  promptAction.showToast({ message: '操作失败' })
}

// ❌ 使用 console.error — 与项目日志方案不统一
} catch (err) {
  console.error('操作失败', err)
}

// ❌ throw 前无日志 — 上下文信息丢失
if (response.code !== 200) {
  throw new Error(response.message)
}
```

### DOMAIN 值分配

| DOMAIN | 文件 |
|--------|------|
| `0x0001` | `service/NetworkService.ets` |
| `0x0002` | `service/AuthService.ets` |
| `0x0003` | `pages/Index.ets` |
| `0x0004` | `components/LoginDialog.ets` |
| `0x0005` | `common/AppConfig.ets` |
| 新增文件按顺序递增 |

## Linting

Config `code-linter.json5` — lints `**/*.ets`，使用 `@performance/recommended` + `@typescript-eslint/recommended`。

忽略目录：`ohosTest/`, `test/`, `mock/`, `build/`, `oh_modules/`, `.preview/`。

## 图标规范

CRITICAL: 所有 UI 图标**必须使用 SVG 资源**，**禁止**使用 3D emoji、Unicode 文本字符或 SymbolGlyph 作为图标。

### SVG 图标存放与命名

- 目录：`src/main/resources/rawfile/`
- 命名：`icon_<用途>.svg`（如 `icon_play.svg`、`icon_search.svg`）
- 引用：`Image($rawfile('icon_xxx.svg'))` + `.fillColor()` 动态着色
- SVG 内默认 fill/stroke 设为 `#FFFFFF`，运行态由代码按状态着色
- 所有 Button / 交互区域统一使用 SVG，不得用 Unicode 文本字符代替

### 现有图标清单

| 文件名 | 用途 |
|---|---|
| `icon_play.svg` | 播放按钮 |
| `icon_pause.svg` | 暂停按钮 |
| `icon_playlist.svg` | 歌单菜单 |
| `icon_search.svg` | 搜索 |
| `icon_edit.svg` | 编辑 / 笔记 |
| `icon_eye.svg` | 密码可见 |
| `icon_eye_off.svg` | 密码隐藏 |
| `icon_music.svg` | 音乐音符（品牌 / 占位） |
| `icon_avatar.svg` | 默认头像 |

### 禁止

- ❌ 3D emoji 图标（`🔍` `📝` `👤` `👁` `🙈` 等）
- ❌ Unicode 文本字符代替图标（包括 `◎` `○` `◉` `♫` `✎` `≡` `►` `‖` 等）
- ❌ SymbolGlyph 代替自定义图标
