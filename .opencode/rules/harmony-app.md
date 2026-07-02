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

## Linting

Config `code-linter.json5` — lints `**/*.ets`，使用 `@performance/recommended` + `@typescript-eslint/recommended`。

忽略目录：`ohosTest/`, `test/`, `mock/`, `build/`, `oh_modules/`, `.preview/`。
