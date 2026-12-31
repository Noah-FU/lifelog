# LifeLog 生活记录

[English](README.md) | 简体中文

一款**离线优先**的 Android 生活管理 App，用 Flutter 构建：记录事件间隔、管理购物清单、追踪商品价格走势。V1.0 所有数据保存在本机 SQLite，无需账号、网络或云服务。

---

## 功能概览

| 模块 | 能力 |
|---|---|
| **Events 事件记录** | 自定义事件（10 种图标 / 6 种颜色）、一键 Record、补录与编辑历史记录、时间区间展示（分钟 / 小时 / 天 / 周 / 月）、详情统计与平均间隔、删除最近记录后自动回退到上一条 |
| **Shopping 购物清单** | 多清单管理、归档与恢复、商品增删改、To Buy / Done 分组、数量与金额实时统计（单价 × 数量）、关联已有商品档案或从清单项创建档案 |
| **Prices 价格追踪** | 商品档案（可选本地图片）、价格记录增删改、按规格分组统计（最新 / 最高 / 最低 / 平均 / 变化）、`fl_chart` 折线图（30 天 / 3 月 / 6 月 / 1 年 / 全部）、历史列表 |
| **Settings 设置** | 中英文切换、跟随系统 / 浅色 / 深色、Classic / Warm orange 主题风格、默认货币、删除前二次确认 |

### 模块联动（手动、幂等）

购物项标记 Done 并填写实际单价后，可手动确认把价格同步到关联商品的历史记录。同步记录保存 `source_shopping_item_id` 并设唯一索引：重复操作只更新已有记录，不会重复创建；用户手动新增的价格记录永不被覆盖。商品档案修改名称或图片，不会改写已完成购物项的快照；删除清单不影响商品档案与价格历史。

### Warm orange 主题

在原有浅色 / 深色切换之外，新增独立的主题风格维度，通过 `AppDesignTokens`（`ThemeExtension`）统一管理色板，默认 Classic，可在设置中随时切换并持久化。三个空状态页配有对应插画。

| Events | Shopping | Prices |
| :---: | :---: | :---: |
| ![Events](design_preview/warm_events.png) | ![Shopping](design_preview/warm_shopping.png) | ![Prices](design_preview/warm_prices.png) |

设计规范与完整色板见 [design_preview/warm_design_system.html](design_preview/warm_design_system.html)。

---

## 技术栈

- **Flutter** 3.50 / **Dart** 3.14（`material_ui` / `cupertino_ui`）
- **状态与导航**：`flutter_riverpod` + `go_router`（`StatefulShellRoute.indexedStack`，三个 Tab 独立导航栈）
- **本地数据库**：`drift` 2.36 + `sqlite3_flutter_libs`，6 张表（`events`、`event_records`、`shopping_lists`、`shopping_items`、`products`、`price_records`），含索引、外键、`PRAGMA foreign_keys = ON` 与迁移策略
- **数据精度**：金额存整数最小货币单位 `*_minor`（每条记录带币种快照，禁止跨币种混算）；数量用 `Decimal` 字符串；绝对时间存 UTC 毫秒；`record_date` 存本地 `YYYY-MM-DD`
- **图表与图片**：`fl_chart` 1.3.2、`image_picker`
- **其他**：`intl`、`decimal`、`uuid`、`shared_preferences`

---

## 目录结构

```text
lib/
├── app/                      # 启动、路由、主题、Design Tokens
│   ├── app.dart
│   ├── bootstrap.dart
│   ├── design_tokens.dart
│   ├── router.dart
│   └── theme.dart
├── core/
│   ├── database/             # 表定义、AppDatabase、DAO（含 .g.dart）
│   ├── l10n/                 # 中英文案
│   ├── providers/            # 数据库、设置、Ticker、Repository Provider
│   ├── utils/                # 金额、时间、统计、图标
│   └── widgets/              # 空状态、确认弹窗、错误视图
├── data/repositories/        # Event / Shopping / Price 仓储
└── features/                 # Feature-first：events / shopping / prices / settings
    └── <feature>/{presentation/pages,presentation/widgets,providers}
assets/illustrations/         # Warm 主题三张空状态插画
design_preview/               # 设计规范页与效果截图
test/
├── app/                      # Widget 流程测试与 golden 截图
├── core/                     # 统计与金额单测
└── db/                       # 内存 SQLite 的数据层与边界回归测试
```

---

## 快速开始

### 环境要求

- Flutter SDK（3.50+，Dart >= 3.10）
- Android SDK（minSdk 24 / targetSdk 36）
- JDK 17
- Android 真机或模拟器（也支持在桌面端跑 widget 测试）

### 运行与测试

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

首次在部分网络环境构建时，SQLite 预编译原生库由 `pubspec.yaml` 中的 `hooks` 配置从镜像下载，并校验官方 SHA-256；若镜像不可用，可删除 `hooks` 段改走官方发布地址。

### 构建安装包

```bash
# 按 ABI 拆分，推荐只安装 arm64-v8a（体积最小）
flutter build apk --debug --split-per-abi

# 通用包（含 armeabi-v7a / arm64-v8a / x86_64）
flutter build apk --debug
```

产物位于 `build/app/outputs/flutter-apk/`。Debug 包使用 Android 默认 debug 签名，可直接覆盖安装；正式发布需自行配置 release keystore（密钥文件已在 `.gitignore` 中排除）。

---

## 测试与验证

当前 **78 个测试用例全部通过**，`flutter analyze` 无问题，golden 基线无漂移：

- 核心算法：时间间隔、金额解析与格式化、三类统计（含规格隔离、货币隔离、单点 / 零值 / 空值）
- 数据层：内存 SQLite 覆盖 CRUD、级联与软删除、重启持久化、唯一索引防重复联动
- Phase 5 边界回归：同日 / 同时间稳定排序、UTC 绝对时间、产品改名不改购物快照、归档只读、删最新后 Latest 回退、跨规格 / 跨货币不比较
- Widget 流程与 golden：三模块端到端操作、设置切换、Warm 主题渲染

---

## V1.0 未包含的功能

按 PRD 范围明确排除或列为后续版本：账号与云同步、自动抓价与条码、拖拽排序与批量完成、单位价格换算、通知提醒、数据导出备份、iOS 构建。项目中不存在这些功能的占位按钮。

---

## 备注

应用名称、文案与主题色板来自 LifeLog PRD；Warm 主题使用三张本地插画作为空状态视觉。已采用 [MIT License](LICENSE) 开源许可证。
