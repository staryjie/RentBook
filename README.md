# 🏠 RentBook —— 把每个月的房租、水费、电费记清楚：抄表 → 账单 → 提醒 → 统计，一站搞定

> 租客自用的房租水电记录与分析 App（Flutter）。抄表计费、月度账单、多级交租提醒、统计图表、合租分摊、读数拍照水印存证、CSV 导出与 iCloud 备份。iOS 优先，兼容 Android。
>
> A rent & utility tracker for tenants, built with Flutter. Meter-based billing (rent / water / electricity), monthly bills, multi-level payment reminders, charts & insights, roommate cost splitting, watermarked meter photos, CSV export & iCloud backup. iOS-first, Android-ready.

![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-blue) ![Framework](https://img.shields.io/badge/framework-Flutter-02569B) ![Status](https://img.shields.io/badge/status-M1~M6%20%E5%8A%9F%E8%83%BD%E5%AE%8C%E6%88%90-brightgreen) ![Version](https://img.shields.io/badge/version-v0.1.0-blue)

<p align="center"><img src="docs/branding/icon-1024.png" width="128" alt="RentBook App 图标"></p>

## ✨ 核心功能

- 📋 **合同管理** —— 租期、押金、交租日（1~28 号或月末）、价格史（调价不回溯历史账单）、可选固定费用项（清洁费/物业费/网费/自定义）、合同附件存档、历史合同冻结只读
- 📷 **抄表计费** —— 水表/电表读数录入（`旧读数 → 新读数` 实时计费），支持拍照上传并自动叠加**时间水印与读数值水印**（位置水印默认关闭，隐私可控），换表例外自动处理
- 🧾 **月度账单** —— 按合同账期自动滚动生成，状态机（待交/已交/逾期/未计费），标记已交时可附加**转账/打款截图**存证，支持手动调整（减免/补收/修正，留痕可撤销）
- ⏰ **多级交租提醒** —— 提前 1/3/7 天 + 当天 + 逾期每日，本地通知直达账单详情
- 📊 **统计分析** —— 费用构成堆叠柱状图（12/24 期/全部，可下钻）、水电金额与用量趋势折线切换、口径饼图、用量异常提示（超近 3 期均值 1.5×）
- 👥 **合租分摊** —— 整租/合租模式切换，室友手动添加；每室友水/电可独立配置人头均摊/固定比例/固定金额，分摊明细随月账单分享
- 📤 **导出与备份** —— CSV 导出（UTF-8 BOM，Excel 直开）、月账单文本分享（含分摊明细）、JSON 全量备份/恢复、iCloud 备份
- 🌙 **体验细节** —— 深色模式、未计费预估金额（房租 + 已启用固定项 + 近 3 期水电均值）、历史账单导入（CSV 列映射/手动补录）

## 📱 原型预览

可点击 HTML 原型（自包含单文件，双击 [prototype/rent_app_prototype.html](prototype/rent_app_prototype.html) 即可在浏览器体验）：iOS 风格 390×844 手机壳、4 个主 Tab、8 个次级页面、18 个底部弹窗，支持 `#s-bills`、`#sheet-pay` 等 hash 深链直达。

| 首页 · 交租倒计时与预估 | 账单列表 · 状态筛选 |
|---|---|
| ![首页](docs/screenshots/01-home.png) | ![账单列表](docs/screenshots/02-bills.png) |
| **账单详情 · 费用明细与调整留痕** | **录入读数 · 实时计费与拍照水印** |
| ![账单详情](docs/screenshots/03-bill-detail.png) | ![录入读数](docs/screenshots/04-meter.png) |
| **统计分析 · 构成与趋势** | **我的 · 提醒/合同/备份** |
| ![统计](docs/screenshots/05-stats.png) | ![我的](docs/screenshots/06-me.png) |
| **合租分摊 · 室友规则** | **标记已交 · 支付凭证截图** |
| ![合租分摊](docs/screenshots/07-roommates.png) | ![标记已交](docs/screenshots/08-sheet-pay.png) |
| **手动调整 · 减免/补收留痕** | **历史账单导入 · CSV/手动** |
| ![手动调整](docs/screenshots/09-sheet-adjust.png) | ![导入历史账单](docs/screenshots/10-sheet-import.png) |

## 📂 文档

| 文档 | 说明 |
|---|---|
| [docs/FEATURES.md](docs/FEATURES.md) | 功能清单（F-01~F-70+，含优先级 P0/P1/P2 与二期范围） |
| [docs/DESIGN.md](docs/DESIGN.md) | 开发文档（技术选型、架构、数据模型、业务规则、里程碑） |
| [CHANGELOG.md](CHANGELOG.md) | 版本变更记录 |
| [prototype/rent_app_prototype.html](prototype/rent_app_prototype.html) | 可点击 HTML 原型（浏览器直接打开，双击即可体验） |

## 🚀 开发进度

功能里程碑 **M1~M6 已全部完成**（详见 [DESIGN.md §5](docs/DESIGN.md) 与 [CHANGELOG.md](CHANGELOG.md)）：

- ✅ M1 工程骨架（Flutter + Riverpod + drift，4 Tab 导航，构建链定版）
- ✅ M2 账期引擎/抄表/账单（真实 drift 数据层 + 首页/账单页）
- ✅ M3 统计三图（fl_chart 堆叠柱状/折线/饼图 + 统计引擎）
- ✅ M4 交租提醒（本地通知 5 级调度 + 深链 + 我的页开关）
- ✅ M4.5 读数拍照水印（image_picker + 位图水印服务）
- ✅ M5 合同管理完善（调价/押金/室友/续租/结束合同，schema v2）
- ✅ M6 导出与备份（CSV/月账单分享/JSON 备份恢复）

质量基线：**83 个测试全部通过 · flutter analyze 0 issue · Android APK 构建验证通过**。

待办（后续版本）：真机冒烟与权限补齐（相机/相册/通知）、历史账单导入落地、iOS 打包（需 macOS/GitHub Actions）。

## 🛠 技术栈

Flutter · Riverpod · drift (SQLite) · fl_chart · flutter_local_notifications · go_router · image_picker + image 水印 · iCloud (平台通道)

## License

[MIT](LICENSE)
