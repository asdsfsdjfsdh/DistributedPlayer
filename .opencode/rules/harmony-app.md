# 鸿蒙 App 代码规范

## 构建命令

- `hvigorw assembleHap` — build debug HAP
- `hvigorw assembleHap -p buildMode=release` — build release HAP
- 不要在此项目运行 `npm install`、`npm test`、`npm run build`、`gradle`、`cmake`

## 目录结构

```
liyang/src/main/ets/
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

## Linting

Config `code-linter.json5` — lints `**/*.ets`，使用 `@performance/recommended` + `@typescript-eslint/recommended`。

忽略目录：`ohosTest/`, `test/`, `mock/`, `build/`, `oh_modules/`, `.preview/`。
