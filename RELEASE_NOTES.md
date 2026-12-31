# LifeLog v1.0.0 — Release Notes / 发布说明

[简体中文](#zh) | [English](#en)

---

<a id="zh"></a>

## 中文版

### LifeLog v1.0.0（Android 试用包）

轻量、完全离线的个人生活管理 App：事件记录、购物清单、价格追踪，数据只保存在手机本地，无需账号、不联网、无云同步。

#### 包含功能

| 模块 | 能力 |
|---|---|
| **Events 事件记录** | 自定义事件（10 图标 / 6 颜色）、一键 Record、补录与编辑历史、时间区间展示（分钟 / 小时 / 天 / 周 / 月）、详情统计与平均间隔、删除最近记录后自动回退上一条 |
| **Shopping 购物清单** | 多清单管理、归档与恢复、商品增删改、To Buy / Done 分组、数量与金额实时统计、关联已有商品或从清单项创建商品档案 |
| **Prices 价格追踪** | 商品档案（支持本地图片）、价格记录增删改、按规格分组统计（最新 / 最高 / 最低 / 平均 / 变化）、折线图（30 天 / 3 月 / 6 月 / 1 年 / 全部）、历史列表 |
| **Settings 设置** | 中英文切换、跟随系统 / 浅色 / 深色、Classic / Warm orange 主题风格、默认货币、删除前二次确认 |

**购物 → 价格手动联动**：购物项标记 Done 并填写实际单价后，可手动确认同步到关联商品的价格历史。同步按 `source_shopping_item_id` 唯一索引保证幂等，重复操作只更新不重复创建；手动录入的价格记录不会被覆盖。

**Warm orange 测试主题**：设置 → Theme style → Warm orange 即可切换，三个模块空状态配有对应插画，默认 Classic 且重启保留；浅色 / 深色切换仍独立可用。

#### 下载与安装

- **推荐**：`app-arm64-v8a-debug.apk`（约 93 MB，Android 7.0+ 的 64 位手机通用）
- 如需兼容较老的 32 位设备，可下载 `app-armeabi-v7a-debug.apk`（约 73 MB）

包名 `com.lifelog.lifelog` · versionCode `2001` · minSdk 24 / targetSdk 36

| 附件 | SHA-256 |
|---|---|
| `app-arm64-v8a-debug.apk` | `41911f1c63e5ebbb0ec38da32b64bdbacee7bbb4deff189d15496225e1380dc8` |
| `app-debug.apk` | `f8ec26576e8d129ddf86318e0c7007efd1204d451a22ffafcda02e62222bc30b` |

#### 注意

- 本次提供的是 **Android debug 签名包**，适合个人试用；不适合上架应用商店。若日后重装或换电脑重新打包，debug 签名不同可能导致覆盖安装提示签名冲突，需先卸载旧版。
- V1.0 不包含账号、云同步、自动抓价、条码扫描、拖拽排序、批量完成、单位价格比较、通知与数据导出。
- 源码与构建说明见 [README.md](README.md)；78 个自动化测试全部通过。

---

<a id="en"></a>

## English version

### LifeLog v1.0.0 (Android preview build)

A lightweight, fully offline personal life log: event tracking, shopping lists, and price history. All data stays on your device — no account, no network calls, no cloud sync.

#### What's included

| Module | Features |
|---|---|
| **Events** | Custom events (10 icons / 6 colors), one-tap Record, backfill & edit history, time-interval display (minutes / hours / days / weeks / months), detail stats with average interval, automatic fallback when deleting the latest record |
| **Shopping** | Multiple lists, archive & restore, item CRUD, To Buy / Done grouping, live quantity & amount totals, link to an existing Product or create one from a list item |
| **Prices** | Product profiles with optional local images, price record CRUD, specification-aware stats (latest / highest / lowest / average / change), line chart (30d / 3m / 6m / 1y / All), history list |
| **Settings** | English / 中文, System / Light / Dark, Classic / Warm orange theme style, default currency, delete confirmations |

**Manual Shopping → Prices linkage**: once an item is marked Done with an actual unit price, you can manually confirm syncing it to the linked product's price history. A unique `source_shopping_item_id` index makes the sync idempotent — repeating it updates the existing record instead of creating duplicates, and manually entered prices are never overwritten.

**Warm orange theme (preview)**: Settings → Theme style → Warm orange. Includes dedicated empty-state illustrations for all three modules. Classic remains the default and persists across restarts; light/dark mode stays independent.

#### Download & install

- **Recommended**: `app-arm64-v8a-debug.apk` (~93 MB, 64-bit Android 7.0+ devices)
- For older 32-bit devices: `app-armeabi-v7a-debug.apk` (~73 MB)

Package `com.lifelog.lifelog` · versionCode `2001` · minSdk 24 / targetSdk 36

| Asset | SHA-256 |
|---|---|
| `app-arm64-v8a-debug.apk` | `41911f1c63e5ebbb0ec38da32b64bdbacee7bbb4deff189d15496225e1380dc8` |
| `app-debug.apk` | `f8ec26576e8d129ddf86318e0c7007efd1204d451a22ffafcda02e62222bc30b` |

#### Notes

- This is a **debug-signed build**, intended for personal testing rather than Play Store distribution. Debug keys differ between machines, so a future rebuild may require uninstalling the old version before reinstalling.
- Not included in V1.0: accounts, cloud sync, automatic price scraping, barcode scanning, drag-and-drop reordering, bulk complete, unit-price comparison, notifications, and data export.
- See [README.md](README.md) for source layout and build commands, or [README_ZH.md](README_ZH.md) for the Chinese version. All 78 automated tests pass.
