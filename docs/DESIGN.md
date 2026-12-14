# 房租记录与分析 App（RentBook）· 开发文档

> 版本：v1.2 · 2026-12-14
> 配套文档：《功能清单》docs/FEATURES.md（验收依据）· 原型 prototype/rent_app_prototype.html
> 开发语言约定：对话、文档、代码注释一律中文

---

## 1. 技术选型

| 领域 | 选型 | 版本（2026-12 调研） | 理由 |
|---|---|---|---|
| 框架 | Flutter | 稳定版 | 用户指定；后期出 Android 版零成本 |
| 状态管理 | Riverpod | ^3.x | 编译安全、适合中型应用、社区主流 |
| 本地数据库 | drift | ^2.35.4 | 类型安全 SQLite ORM、响应式 Stream、支持事务/迁移，未来可平滑扩 Android/桌面 |
| 图表 | fl_chart | ^1.3.2 | 堆叠柱状/折线/饼图齐全，MIT，2.4M 下载活跃维护 |
| 本地通知 | flutter_local_notifications | ^23.0.4 | iOS/Android 双端，支持定时/重复/点击回调，Flutter Favorite |
| 通知时区 | timezone | 最新 | zonedSchedule 依赖，处理夏令时 |
| 文件选取 | file_picker | 最新 | 合同 PDF/图片选取（iOS 文件 App + 相册） |
| 拍照水印 | image_picker（拍摄）+ camera_windows/camera 定制预览 或 image 包后处理 | 最新 | 读数拍照存证：拍摄时间水印用 image 包在照片上绘制（时间 + 读数值）；位置水印默认关闭（隐私）；方案对比见 §4 |
| 分享 | share_plus | 最新 | 系统分享面板（CSV/账单文本/合同原件/读数照片） |
| 路由 | go_router | 最新 | 声明式路由，支持通知深链（/bills/:id） |
| 权限 | photo（附件保存）/ file system 自管 | — | 避免多余插件 |
| 备份 | NSFileManager iCloud（平台通道小插件或 icloud_storage 包） | — | 数据库文件同步至 iCloud Drive |

以上版本号为调研时点最新稳定版，开发时以 `flutter pub add` 实际拉取版本为准。

> 本机环境注意：flutter 命令一律加 `--no-version-check`（本机网络到不了 GitHub 时 flutter 启动会挂死）。

## 2. 架构设计

### 2.1 分层架构（Android 预留：业务层不得泄漏 iOS-only API）

```
lib/
├── main.dart                 # 入口：初始化 DB/通知/主题
├── app.dart                  # MaterialApp + go_router + 主题
├── core/                     # 通用基础
│   ├── theme/                # 亮/暗主题（Cupertino 观感、Material 3 组件）
│   ├── router/               # go_router 路由表 + 通知深链
│   └── utils/                # 日期/金额格式化（中文习惯）
├── data/
│   ├── database/             # drift：表定义、AppDatabase、DAO、migration
│   ├── repositories/         # 仓储接口 + drift 实现（合同/账单/读数/设置）
│   └── services/             # NotificationService / ExportService / ICloudBackupService / ShareService
├── domain/                   # 纯 Dart 业务规则（无 Flutter 依赖，可单测）
│   ├── billing/              # 账期计算、折算、计费、状态机、异常检测
│   └── split/                # 合租分摊算法
├── providers/                # Riverpod providers（DB 流 → UI）
└── ui/
    ├── contracts/            # 合同列表/编辑/详情/附件预览
    ├── bills/                # 账单列表/录入读数/账单详情/标记已交
    ├── stats/                # 统计页（柱状/折线/饼图/统计卡）
    ├── settings/             # 提醒设置/备份恢复/关于
    └── shared/               # 通用组件（金额卡、状态徽章、空态页）
```

### 2.2 数据模型（drift 表定义，13 张）

```
contracts 合同
  id PK · start_date · end_date? · monthly_rent · deposit
  payment_day (1~28 或 31 表示月末；变更走下方 payment_day_history 下期生效)
  status (active/ended) · note?
  rent_mode (shared/whole)         # 合租/整租；whole 时 roommates 为空、分摊不参与计算
  deposit_status (none/held/partial/returned/disputed) · deposit_returned_cents? · deposit_note?
  deposit_paid_date?               # 缴纳日期

payment_day_history 交租日变更历史（版本化：下期生效，历史账单不变）
  id PK · contract_id FK · payment_day · effective_from · created_at

price_history 单价/租金变更历史（调价不回溯的依据）
  id PK · contract_id FK · kind (rent/water/electricity)
  monthly_rent_cents · water_unit_price · elec_unit_price
  effective_from (账期起点日从此刻起适用) · created_at

fixed_fees 可选固定费用项（跟合同走；内置预设：清洁费 / 物业费，另支持自定义名称）
  id PK · contract_id FK · name · amount_cents · active (启用才计费) · effective_from · created_at
  启用/停用/改金额均写快照，自下一账期生效，历史账单不回溯

roommates 室友（初始为空，用户手动添加；整租模式不添加）
  id PK · contract_id FK · name · remark

split_rules 分摊规则（每室友 × 水电各一条）
  id PK · contract_id FK · roommate_id FK · kind (water/electricity)
  mode (per_head/ratio/fixed) · ratio? (0~1) · fixed_cents?

meter_events 读数事件（含换表例外）
  id PK · contract_id FK · kind (water/electricity)
  reading · prev_reading? · reading_date · period_id FK?
  event_type (normal/replace/estimate)
  replace_old_final? · replace_new_base?   # 换表：旧表止数+新表底数
  is_estimate (估读标记：本期读数为估算值，下期仍以估读前的真实读数为基线)
  photo_path?                              # 读数照片（沙盒路径，可空）

meter_photos 读数照片（一张读数可多角度多张）
  id PK · meter_event_id FK · file_path(沙盒) · taken_at(拍摄时间/无则录入时间)
  watermark_json(时间/读数/位置开关快照) · created_at

billing_periods 账期
  id PK · contract_id FK · seq · period_start · period_end · due_date
  is_partial (非整月标志)

bills 月账单
  id PK · period_id FK unique · status (upcoming/pending/paid/overdue)
  rent_cents · water_cents · elec_cents · fixed_cents · adjust_cents
  total_cents · paid_amount_cents?（实付金额，null=未记录，可≠total） · pay_method? · paid_at? · note? · proof_path?（转账/打款截图）
  （设计稿曾规划 imported 标记列，M7 实现未加：历史导入的账单交租日在过去或已交，天然不进未来提醒计划）

bill_splits 分摊结果（快照，规则变更不影响历史）
  id PK · bill_id FK · roommate_id FK · kind (water/electricity) · amount_cents

attachments 合同附件
  id PK · contract_id FK · file_path(沙盒) · mime_type (魔数判定：image/* | application/pdf | application/zip | application/octet-stream) · created_at
  MIME 判定见 domain/attachment.dart::attachmentMimeFromBytes（读取前 16 字节）；扩展名仅在纯文本兜底。

app_settings KV 设置（通知开关/时间/提前天数组合等）
  key PK · value
```

索引：`meter_events(contract_id, kind, reading_date)`、`bills(status)`、`billing_periods(contract_id, seq)`。

### 2.3 核心业务规则（domain 层实现，全部可单测）

1. **账期生成**：以 `due_day` 锚定滚动生成。账期 N = [上一交租日 + 1 天 00:00, 本交租日 24:00]；`due_day=-1`（月末）时取当月最后一天（2 月取 28/29）。首个账期从 `contract.start_date` 起，可能非整月。
2. **计费**：`water_amount = (reading − prev) × price_as_of(period_start)`；价格取 `price_history` 中 `effective_from ≤ period_start` 的最新一条（不回溯）。
3. **折算**：非整月账期 `rent = monthly_rent × 实际天数 ÷ 30`（分母固定 30，文档约定）；固定项同样折算；水电按实际用量不折算。
4. **状态机**：`upcoming`（预生成占位）→ 录读数 → `pending`；交租日次日 0 点未交 → `overdue`；标记支付 → `paid`（记录实付/方式/时间）。逾期每日提醒在标记 paid 时全部取消。
5. **补录修正**：对已生成账单的期间补录/修改读数 → 重算该账单（update 而非 insert），不跨月重复计费。读数录错走同一路径（改读数→自动重算）；**不提供「手工修正金额」的调整类型**——手动调整仅限减免（减少应付）/补收（增加应付）两类（adjustment_amount 带方向），保证金额永远与读数一致、可追溯。
6. **读数回退与换表（F39）**：读数允许低于上期（如 28→8），按用户输入原值记录，**不强制改数、不弹换表/估读**；本期用量由统一纯函数 `billableUsage(reading, baseline) = reading >= baseline ? reading - baseline : reading`（`domain/billing_engine.dart`）计算——回退时视为表从 0 重新起算，按读数本身计费，避免负用量/负账单。所有计算点（账单 `billing_repository::_billableUsage`、统计 `stats_repository::_usageOf`、导出 `export_service`、账单详情、首页异常检测、录入页预览/确认）均复用该函数。**换表为可选独立流程**（合同详情/录入页底部入口）：登记旧表止数与新表底数（`newMeterBase`），有底数时基线取底数，仍按同一函数计算（底数 0 时 12.6−0=12.6）。`is_estimate` 字段保留兼容历史导入，UI 不再提供估读入口。
7. **异常检测（F43 三口径）**：命中任一即提示（只提示不拦截录入）——①近 3 期均值 ×1.5（有历史时）②上期用量 ×1.15 ③绝对阈值兜底（水 200 m³ / 电 2000 kWh）；收敛为纯函数 `domain/billing_engine.dart::isAbnormalUsage(usage, avg3, last, absolute)`，录入页实时提示与统计页图表 ❗ 标记共用同一口径。不做换季与天数归一化（v1 从简）。
8. **分摊**：合同 `rent_mode=solo`（整租）时跳过分摊计算，账单全额计入个人支出；`shared` 时水/电各自独立按 mode 计算；`ratio` 模式校验合计 = 100%；`fixed` 模式校验合计 ≤ 当期该项费用，余量默认归属用户本人；结果快照进 `bill_splits`。分摊只影响「我的应付」，不改账单总额。**室友名单初始为空，由用户手动添加**；无室友时不产生分摊明细。
9. **支付凭证**：标记已交时可附加转账/打款截图（可选），存 `payment_proofs`（本机 Documents/proofs/ + iCloud 备份）；账单详情可预览/补传/更换；仅存档备查，不做 OCR 识别。
10. **通知排程**：每账单最多 5 条（提前 1/3/7 天 + 当天 + 逾期每日上限 30 天，iOS pending 64 条上限内）。深链 payload = `/bills/:id`。
11. **租期/交租日调整**：改结束日期（续租/缩短）→ 重算未来 `upcoming` 账期与提醒（已付费历史不动）；改 `due_day` → 自下一账期生效（写 history 快照，本期及以前账期不变）。生效日规则收敛到纯函数 `domain/payment_day.dart::nextEffectiveDate`：有账期取期末次日 00:00（剥离期末 23:59:59），无账期取「明天 00:00」，UI 与 Repository 共用同一口径。
12. **历史导入**：CSV 每行先校验（月份格式/金额/状态枚举），映射到 `bills` 插入；同合同同月份已存在账单的行跳过并计数上报；手动补录走同一入口，水电「用量或金额」二选一，金额直接写入、用量按当期单价折算。**实现差异（M7）**：① 导入写入的历史期次 `generated=true`，账单状态按 CSV「状态」列映射（已交/待交/逾期）；② `bills` 表未加 `imported` 列——提醒不重复的原因是「已交账单天然不进提醒计划」且历史期次交租日在过去（`upcomingBills` 只取未来 60 天），待交/逾期的历史补录会计入提醒（设计取舍：用户补录待交历史账单仍应被催收）；③ 导入命中既有期次时 upsert 该期账单，未命中时新建当月 1 日~月末的历史期次。**M8 补充**：CSV 可带「水表读数/电表读数」列——同事务写入 meter_events（抄表日 = 导入月月末、previousReading 按「早于本月的最近一条读数」推导读数链、无历史则 0、备注「历史导入」）；水电趋势折线按读数链聚合（无基线首期 usage=null 不画点不虚增），单价取「effectiveFrom <= 抄表日」最近一条（无则回退价格史最早一条）；柱状图（月度支出构成）口径 = bills 实际金额列。**M9 补充**：导入只有读数列（无金额列）时，有基线月份自动按（本期读数 − 上期读数）× 当期单价回填 `bills.waterCents/elecCents` 并把差额计入 `totalCents`（CSV 金额列优先）；首期无基线（previousReading=0 且无换表底数）不回填不虚增（账单水电 0、折线不画点）。
13. **未计费预估**：`upcoming` 账单无金额时，首页/账单列表显示预估：`monthly_rent + Σ(active 固定项) + 近 3 期水电均值`（无历史水电则该项显示「—」，预估退化为固定部分）；统一标注「预估 · 未计费」；预估仅展示、不写入 `bills`、不参与统计与提醒金额。
14. **固定项生效口径**：`fixed_fees.active` 与 `monthly_amount` 的每次变更写快照；账单计费取「账期起点日 ≤ 生效日」的最新快照——启用/停用/改金额均自下一账期生效，历史账单不回溯；未启用固定项在账单明细显示「未启用」占位行（不计费）。

### 2.4 通知深链流程

通知点击 → `onDidReceiveNotificationResponse` → payload 路由 → go_router `push(/bills/:id)`；App 未启动时经 `getNotificationAppLaunchDetails` 在 main 中处理。

## 3. 页面结构与导航

底部 Tab × 4（iOS 风格）：

| Tab | 页面 | 核心内容 |
|---|---|---|
| 首页 | Dashboard | 当前合同卡片（月租/交租日/地址备注）、交租倒计时条（读数未录时显示「预估 · 未计费」金额并附估算口径说明，见规则 13）、最新账单状态、下一期待办（距交租天数）、快捷录读数入口 |
| 账单 | BillsList | 按账期倒序；状态徽章（待交/已交/逾期/未计费）；筛选（状态/年份）；下拉刷新 |
| 统计 | Stats | 统计卡 + 堆叠柱状图（12/24/全部）+ 水电折线（金额/用量切换）+ 饼图（口径切换）+ 异常标记 |
| 我的 | Settings | 提醒设置（全局开关/时间/提前天数）、导入历史账单（CSV/手动）、备份与恢复（iCloud 状态/手动导出 JSON/恢复）、合同附件入口、关于 |

### 3.1 次级页面（全屏路由，不带 Tab 栏，返回回上一级）

| 页面 | 路由 | 入口 | 核心内容与交互 |
|---|---|---|---|
| 账单详情 | `/bills/:id` | 账单列表点击某期 | 明细四行（房租/水费/电费/固定项）+ 调整行；抄表照片与读数；支付凭证图；室友分摊明细；操作=标记已交 / 手动调整 / 分享。状态徽章与列表同源；逾期由交租日次日 0 点状态机推导 |
| 录读数 | `/bills/meter/:contractId` | 首页快捷入口 / 账单详情 | 水表、电表双卡输入新读数，实时预览用量与费用；每表可拍照或相册选图并叠加时间+读数水印（位置水印默认关）；读数可低于上期，按输入原值记录、从 0 起算计费（F39，不强制换表/估读）；同账期同表再次保存为替换（基线不变）；水表回车跳电表、电表回车收键盘 |
| 合同详情 | `/contracts/:id` | 首页合同卡片 / 我的附件入口 | hero 概览卡（租金/租期/交租日/状态）；押金卡（5 状态+退还进度+缴纳日期）；固定项卡（启用列表+停用）；室友卡（整租空态+规则入口）；调价卡（当前单价+改价）；附件卡（选文件/预览/导出）；危险区（结束合同/调整租期含续租）；交租日行可点改（下期生效） |
| 合同编辑（新建/编辑） | `/contracts/new`、`/contracts/:id/edit` | 合同详情右上「编辑」/ 我的「新建合同」 | 原型 s-cedit 四步表单：①基础信息（含月租/押金/交租日）→②价格→③固定费用项→④室友与分摊；固定项在编辑态就地启用/停用/设金额；室友跳独立页；编辑态回填现有值，改价自下期生效、历史账单不回溯 |
| 室友分摊 | `/contracts/:id/roommates` | 合同详情室友卡「管理分摊规则 ›」 | 整租/合租切换；室友手动添加（姓名+备注，含演示数据入口）；水/电两类规则各自独立选 perHead/ratio/fixed（ratio 存 0~1、fixed 存分），比例合计校验；整租不展示室友/规则、不生成分摊；规则不回溯，生成账单时按当前规则写分摊快照 |
| 换表登记 | `/contracts/:id/meter-replace` | 合同详情 / 录读数底部引导文案（可选流程，非回退强制入口） | 登记旧表止数 + 新表底数，生成带 `newMeterBase` 的抄表事件；旧表段按旧表止数计费，新表段待录入新表读数后按新底数计算；预览卡只展示旧表段 |
| 提醒设置 | `/remind` | 我的「提醒设置」 | 全局开关/通知时间（sh-time 选时）/提前天数 0~10 自定义 + 当天 + 逾期每日；每次变更走 `_reschedule`：重算提醒计划→清空 pending→按新配置重排；iOS 本地通知点击深链跳对应账单 |
| 历史账单导入 | `/import` | 我的「导入历史账单」 | 分流首屏：CSV 向导 / 手动补录；CSV=选文件→列映射确认（month 缺失阻断）→预览（可写/重复/错误统计）→事务写入，同月已存在跳过；手动=月份/房租必填，水电「用量或金额」二选一，用量按当期单价折算 |
| 附件预览 | 系统查看器 | 合同详情附件卡点击图片/PDF | 图片走应用内预览，PDF/Office 走分享面板「导出原件」；MIME 由文件头魔数判定（见 §4）；隐私：不记录、不外传路径 |

### 3.2 弹窗（底部 sheet / 居中 dialog，依附当前页）

| 弹窗 | 入口 | 作用 |
|---|---|---|
| 标记已交 | 账单详情 | 实付金额（可≠应付）、支付方式 5 选、时间、备注、可选转账/打款截图凭证；逾期后补记已交 |
| 手动调整 | 账单详情 | 减免/补收/修正，写调整行并重算合计 |
| 改价 | 合同详情调价卡 | 填新租金/水单价/电单价，自下期生效、不回溯 |
| 筛选 | 账单列表 | 状态（待交/已交/逾期/未计费）+ 年份 + 合同 chips |
| 月账单分享 | 账单详情/列表 | 文本月账单，可隐藏合同标题/备注/调整生成室友版，可附抄表照片 |
| CSV 导出 | 账单列表/我的 | 导出 UTF-8 with BOM 的账单 CSV（含实付列） |
| 恢复备份 | 我的 | 选 JSON 备份覆盖当前数据，覆盖前警告 + 本地安全备份 |
| 生成账单确认 | 录读数保存时 | 金额带入当前录入读数，确认后写抄表事件并重算当期账单 |
| 拍照水印说明 | 录读数拍照入口 | 说明时间水印不可关、读数水印自动、位置水印默认关（设置可开） |
| 结束合同 | 合同详情危险区 | 冻结只读、最后一期结算、押金退还 |
| 通知时间 | 提醒设置 | 选择每日提醒时刻 |
| 押金管理 | 合同详情押金卡 | 状态流转 none→held→(partial/returned/disputed)，退还金额 ≤ 押金，缴纳日期 |
| 调整租期 | 合同详情危险区 | 自然年月调整起止日（可清空结束日）+ 续租快捷项，重算未来账期与提醒 |
| 交租日修改 | 合同详情交租日行 | 1~28 或月末 chips，自下一账期生效（无账期退化明天 00:00） |
| 添加室友 | 室友分摊页 | 姓名 + 备注，含「载入演示室友」入口 |
| 历史账单导入 | 我的 | 原型 sh-import 分流弹窗（实际落地为 `/import` 全屏页，弹窗仅保留演示） |
| 启用固定费用项 | 合同编辑/详情 | 清洁费/物业费/自定义，设月金额自下期生效 |

## 4. 关键实现要点

- **drift 迁移**：schema 版本从 v1 起，所有变更走 `MigrationStrategy.onUpgrade` + stepByStep。
- **金额精度**：全库金额用整型分存储（`int` cents），UI 层格式化两位小数；读数允许 1 位小数（×10 存整）。
- **单价变更 UX**：合同详情「改价」入口 → 弹窗填新价 → 写 price_history 并提示「自下期生效」。
- **通知权限**：首次进入提醒设置页时 `requestPermissions(alert/badge/sound)`；拒绝后展示引导文案 + 跳系统设置按钮。
- **iCloud 备份**：数据库文件路径纳入 iCloud 容器（Documents）；启动时检测 iCloud 可用性，失败静默降级并只提示一次；手动「立即备份」入口做显式 copy。恢复 = 用备份文件覆盖前先做本地安全备份。
- **读数照片水印**：image_picker 拍摄后用 image 包在底部绘制半透明黑条水印（拍摄时间 yyyy-MM-dd HH:mm + 读数值；位置水印默认关、设置可开）。实现于 core/（PhotoWatermarkService），可单测；照片存应用沙盒 Documents/photos/，随 iCloud 备份。方案对比：camera 插件实时叠加（效果好但集成重，二期评估）vs image 包后处理（简单可靠，一期采用）。
- **水印可读性（F43）**：字号按原图宽度自适应（≥1200px 用 `img.arial48`、≥600px 用 arial24、否则 arial14），黑条高度随字号取 max(72, …) 保证缩略图可见；`buildReadingLine` 把 `m³` 转 `m3` 规避 `image` 包内置 ASCII 字库缺字（³ 为上标）；录入页预览叠加「时间 + 读数」两行文字；账单详情缩略图 `BoxFit.contain` 防裁掉底部水印条。
- **版本号注入（F44）**：`core/build_info.dart` 读 `String.fromEnvironment('COMMIT_HASH'/'APP_VERSION')`；`app/build_release.ps1` 取 `git rev-parse --short HEAD`（工作区脏时附 `-dirty`）+ 解析 pubspec version，构建时 `--dart-define` 注入，「我的-通用-版本」显示 `RentBook 1.0.0+1 · 424b51c`。**注意 PowerShell 坑**：`if (git diff --quiet)` 判断的是空 stdout（falsy）而非退出码，会永远标脏；改用 `git status --porcelain` 的输出是否为空判断。commit 哈希不能写 Android versionCode / iOS CFBundleVersion（只允许整数），故走 dart-define 而非 pubspec。
- **CSV**：UTF-8 with BOM；列 = 账期/起止/交租日/房租/水量/水费/电量/电费/固定项/调整/合计/状态/支付方式/实付/备注。
- **脱敏**：日志框架统一走 `Logger`，禁止打印地址/姓名/金额明文（金额可打、姓名地址必须截断）。
- **测试**（遵循全局约定）：domain 层单测覆盖账期/计费/折算/分摊/状态机（目标 ≥90%）；service 层 mock 外部依赖；Widget 测试覆盖录入表单校验与账单列表渲染。

## 5. 里程碑

| 阶段 | 内容 | 预估 |
|---|---|---|
| M1 | 工程骨架 + drift 建表 + 合同 CRUD + 基础导航/主题 | 1 周 |
| M2 | 账期引擎 + 抄表录入 + 账单生成/状态机 + 换表例外 | 1.5 周 |
| M3 | 多级提醒 + 深链 + 通知设置 | 0.5 周 |
| M4 | 统计页三图 + 统计卡 + 异常标记 | 1 周 |
| M5 | 合租分摊 + 导出 CSV + 月账单分享 + 备份/iCloud | 1 周 |
| M6 | 打磨（深色/空态/错误态）+ 测试补齐 + TestFlight | 0.5 周 |
| 二期 | iOS Widget、历史合同对比、OCR | — |

## 6. 风险与对策

| 风险 | 对策 |
|---|---|
| iOS 64 条 pending 通知上限 | 每账单 ≤5 条；排程前清理过期；超限时只保最近账期 |
| 国产安卓杀后台致通知不准 | 本期不发 Android 版；二期接入 WorkManager 前台服务方案 |
| drift 生成代码与 CI 缓存冲突 | build_runner 产物入库前统一 `dart run build_runner build --delete-conflicting-outputs` |
| iCloud 不可用（未登录/满额） | 启动检测 + 手动导出 JSON 兜底 |
| 通知点击深链在 App 冷启动时丢失 | main 中统一处理 launchDetails后再进首屏 |

## 7. 待用户确认项

1. ~~App 名称~~ 已定：**RentBook**（2026-12-05 用户确认）
2. **通知默认时间** 09:00 是否合适
3. ~~图标与主色~~ 已定：**方案 A · 清爽账本蓝**（2026-12-06 用户确认）

## 8. 品牌规范（2026-12-06 定案）

- **App 图标**：方案 A「清爽账本蓝」——蓝色渐变底 + 白色房屋 + 金色 ¥ 金币 + 白色账本卡。源文件 `docs/branding/icon_square.html`（256px 设计稿，`--force-device-scale-factor=4` 无头 Chrome 导出）；成品 `docs/branding/icon-1024.png`（1024×1024，全出血方形、透明底外无内容）；双方案对比 `docs/branding/icon_proposals.html` + `proposals-preview.png`。
- **主题色板**（与图标渐变同源）：
  | 令牌 | 值 | 用途 |
  |---|---|---|
  | primary | `#2F6FE8` | 主按钮/选中态/链接/Tab 高亮（原型 `--blue`） |
  | primaryLight | `#3E8BFF` | 渐变起点/浅色强调 |
  | primaryDark | `#2456C4` | 渐变终点/按压态 |
  | accent（金币） | `#FFC53D` | 金额强调/图标点缀，不作为可交互色 |
  | surface | `#F2F6FF` | 蓝调浅背景（预览条/浅色卡片备选） |
  | 语义色沿用 iOS 默认：water `#00C7BE` · elec/orange `#FF9500` · fixed/purple `#AF52DE` · green `#34C759` · red `#FF3B30`
- **Flutter 落地**：`ColorScheme.fromSeed(seedColor: Color(0xFF2F6FE8))` + 深色模式同 seed；图标在 M1 工程骨架时按 apple_icons 生成全套尺寸（20/29/…/1024，含暗黑模式与 tint 变体可后补）。
- **深色模式实现（M10，2026-12-06 真机验证通过）**：`lib/core/palette.dart` 定义 14 个语义色槽位（PaletteSlot：scaffold/card/subgroup/textPrimary/textSecondary/textTertiary/border/chipBg/chipText/inputTint/badgeGreenBg/badgeOrangeBg/badgeRedBg/badgeGreyBg），`appPalette(context, slot)` 按当前 Brightness 取浅/暗双套值；暗色=纯黑底 + `#1C1C1E` 卡 + `#2C2C2E` chip + 深底徽章。`themeModeProvider`（SP key `theme_mode`）持久化 系统/浅色/深色 三选，我的页外观分组 SegmentedButton 切换。页面代码禁止硬编码浅色系（批量替换 7 文件完成；hero 渐变上的白字、修正黄条/错误条等深色专项单独调色）。

## 9. UI 原型对齐（2026-12-06，feature/ui-prototype-align）

- 以 `prototype/rent_app_prototype.html`（1158 行）为基准，逐页对齐 Flutter 实现的 10 个界面：首页（hero 卡 + due-strip 三行 + 本月水电预估 + 待办卡 + 最近账单横滚）、账单列表（筛选 + 状态徽章 + 归档）、账单详情（合计卡居中 + 明细行用量×单价 + 固定项 + 支付凭证 + 分摊空态/明细）、录读数（notice 条 + 双表卡实时计费 + 异常提示 + 本单预览）、统计（4 统计卡 + 堆叠柱 + 折线 + donut 饼图 + 异常标记）、我的（4 组卡）、合同详情（右上「编辑」入口）、合同编辑（4 步分区表单）、室友分摊、提醒设置。
- 新增路由 `/contracts/:id/edit` → `ContractEditPage(contractId:)`（置于 `/contracts/new` 与 `/contracts/:id` 之间），编辑模式从 DB 回填合同字段与 `repo.currentUnitPrice`；保存走 `db.updateContract` + `changePrice(effectiveFrom: nextPeriodStart(id))`，历史账单不回溯。
- `BillingRepository` 补充 3 个查询方法：`meterBefore(contractId, kind, beforeId)`（首页异常检测）、`updateProofPath(billId, path)`（支付凭证图）、`billSplitLines(billId)`（分摊明细 join 室友名，`SplitLineView`）。
- 验证：`flutter analyze` No issues；`flutter test` 132 项全通过；`flutter build apk --release` 成功（28.5MB）；真机 `com.staryjie.rentbook`（1200×2670）逐页截图比对通过，截图存 `prototype/device-*.png`（6 张）。

## 10. 弹窗与次级页真机验证（2026-12-06）

逐页点开验证 11 弹窗 + 7 次级页（截图 `prototype/v-*.png`）：

- **验证通过**：拍照选图（自动叠「已加时间水印」缩略图）、筛选（状态 chips 选中即关）、标记已交（5 支付方式 + 未选禁用确认）、手动调整（减免/补收 + 金额 + 备注）、调价（自动算下期生效日 2027-02-06 + 当前值预填）、添加室友（姓名+备注）、结束合同（押金结算 4 状态 + 不可撤销警告）、从备份恢复（覆盖警告 + 红色恢复按钮）、CSV 导出（直出系统分享面板，文件名 rentbook_bills_YYYY-MM-DD_HH-mm-ss.csv）；测试通知（toast + 通知栏）、导入历史账单（CSV/手动两入口）、合同详情/编辑、账单详情（已交/待交态按钮组、分摊空态）。
- **发现并修复的 bug**：账单详情分摊空态「去添加室友 ›」原跳 `/contracts/:id/roommates`（无此路由，真机报 Page Not Found）；改为跳 `/contracts/:id`（合同详情页的「👥 室友」卡内添加），已加注释。
- **已知差异已于 2026-12-06 当晚全部补齐**（对应原型逐项落地，见 §11）：
  1. 拍照水印说明弹窗（sh-photo）：点拍照/相册先弹水印规则说明，再选相机/相册。
  2. 生成账单确认弹窗（sh-gen）：点「生成账单」先弹分项明细+合计+提醒排程说明，确认才写库。
  3. 换表登记页（s-replace）：新增 `/contracts/:id/meter-replace`，合同详情与录读数页均有入口；同步修复计费基线（newMeterBase 优先）与换表后正常录数的替换校验/底数保留。
  4. 筛选弹窗：状态多选 + 年份 + 合同维度，选中即刷新、不自动关，应用/重置按原型。
  5. CSV 导出确认弹窗（sh-export）：范围（当前合同/今年/全部历史）+ 列说明 + BOM 提示，过滤真正生效。

## 11. 补齐原型差异（2026-12-06）

逐项对齐原型 DOM（sh-filter/sh-export/sh-gen/sh-photo/s-replace），Flutter 侧改动：

- **换表登记**：`ui/bills/meter_replace_page.dart`（水/电切换、旧表止数/新表底数/日期/备注、分段用量预览）+ `core/router.dart` 根级路由 `/contracts/:id/meter-replace` + `ui/contract/contract_detail_page.dart` 入口按钮；录读数页底部引导文案改为可点击直达。计费口径与统计侧统一为 `reading - (newMeterBase ?? previousReading)`（`data/billing_repository.dart::_billableUsage`），`generateBill` 两条水电计费均改用它。
- **换表链路闭环**（agent 复核发现并修复）：`recordMeterEvent` 账期替换路径 ①校验基线改用 `existing.newMeterBase ?? existing.previousReading`（换表后读新表数字远小于旧表止数，避免误判回退抛错）；②`newMeterBase` 在无显式传入时用 `Value.absent()` 保留已登记底数（否则被清成 null，计费退回 previousReading 得负用量）。`meter_entry_page.dart` 的录入基线同样改为 `(periodW ?? latestW)?.newMeterBase ?? previousReading ?? reading`。新增回归测试覆盖换表后正常录数。
- **确认弹窗**：`meter_entry_page.dart` 新增 `_confirmGenerate`（分项/合计/提醒档位 提前7/3/1天+当天+逾期 09:00，按 reminder_engine 实现而非原型简版文案）与 `_showPhotoInfo`（水印规则 5 行 + 打开相机/从相册选择），确认后才执行原保存/选图逻辑。
- **筛选**：`ui/bills/bills_page.dart` 状态 Set 多选（all 互斥）+ 年份/合同 UI 层过滤，弹窗 `StatefulBuilder` 选中即刷新不关窗，应用/重置按钮。
- **CSV 导出**：`data/export_service.dart::exportBillsCsv({int? contractId, int? year})` 加过滤参数，`_collectBillEntries` 同步（不传参保持全量向后兼容）；`ui/me/me_page.dart` 确认弹窗选范围后调用。
- **验证**：`flutter --no-version-check analyze --no-pub` → No issues found；`flutter --no-version-check test --no-pub` → 137 项全通过（新增换表回归 1 + 换表 agent 2 + CSV agent 2）。

## 12. 第二轮原型全量对齐（2026-12-07，feature/prototype-full-align）

对照原型逐项补齐上一轮遗漏的次级页与弹窗交互，数据模型升容：

- **数据模型**：`schemaVersion` 2→3；新增 `payment_day_history` 表（交租日版本化，下期生效）；`contracts` 增 `deposit_paid_date`；`bills` 增 `proof_path`。共 13 张表（原 `payment_proofs` 表设计取消，支付凭证改存 `bills.proof_path` 单字段，与实现一致）。`AppDatabase` 构造注入 `BillingRepository`，`changePaymentDay`/`adjustTerm` 尾部调 `recalcFutureBills` 重算未来未付账单。
- **次级页/弹窗**：合同详情交租日行可点 → `_PaydaySheet`（1/15/20/月末 chips，下期生效）；押金弹窗补「缴纳日期」与 5 状态；新增 `_AttachmentsCard`（file_picker 选文件、按扩展名映射 mime、增删附件）；`_RenewSheet` 改「调整租期」（自然年月 + 可清空结束日）；室友卡加「管理分摊规则 ›」跳 `/contracts/:id/roommates`；新增 `/remind` 提醒设置页、`/contracts/:id/roommates` 室友分摊页。
- **业务规则补齐**：`changePaymentDay` 写历史快照并校验 1~28/31；`adjustTerm`（续租/缩短）重算未来账期；`setRentMode`（整租/合租）；`upsertSplitRule`（perHead/ratio/fixed，ratio 合计校验）；附件 CRUD；`updateDeposit` 缴纳日期；`reminder_config`（提前档位 0~10 自定义、当天开关、逾期每日）；`ShareOptions`（月账单分享可隐藏合同标题/备注/调整，供室友版）。
- **导出/恢复**：`exportBackup` 补导出 `payment_day_history`，恢复覆盖 13 表；`schemaVersion` 升 3。`buildMonthlyBillText` 修复无备注时输出 `📝 null` 的真实 bug（新测试暴露，先写失败测试再修）。
- **验证**：`flutter --no-version-check test --no-pub` → **164 项全通过**；`flutter --no-version-check analyze --no-pub` → 0 error（11 条 info 为 lint 建议：use_build_context_synchronously / prefer_const / deprecated surfaceVariant / unused _modeLabel，不阻塞）。新增测试文件 `split_engine_test.dart`、`settings_repository_test.dart`，并为上述全部新功能补测试，遵循「新功能必带测试」铁律。
- **已知不足**：① 无真机逐页截图回归（ACL 设备 `adb input tap` 点内容区无效，界面靠 widget 测试钉住）；② 提醒通知配置仅在 App 内生效，未做 iOS 真机通知排程验证。
- **以下两项已于 M11 修复**：③ 合同附件 mime 已改为文件头魔数探测（见规则/数据模型处）；④ 交租日无账期 fallback 收敛到 `nextEffectiveDate`（明天 00:00），不再是携带时分秒的 now+1天。

## 13. Git 分支模型（2026-12-07 梳理定案）

历史 M1~M10 均「feature 分支 → `--no-ff` 直接合 main」，与「main 只放里程碑」约定不符。本次兼容式梳理（历史提交不重写、不 force push）：

- **分支职责**：`main` 只放可发布里程碑（每次一个 `--no-ff` 合并点 + tag `v0.x.y-mNN`）；`develop` 为日常集成分支；`feature/*`、`fix/*`、`docs/*` 从 `develop` 切、squash 合回 `develop`；`hotfix/*` 从 `main` 切、合 `main` 后 `--no-ff` 回灌 `develop`。
- **本次动作**：① 从 main 切出 `develop` 并推送 `origin/develop`；② `feature/prototype-full-align` squash 合回 `develop`（提交 4901116），本轮 feature 分支保留至里程碑合并后再删；③ 删除已合进 main 的 3 个旧分支 `feature/ui-prototype-align`、`fix/m2-input-focus-meter-baseline`、`fix/m3-save-button-clipped`（远端本就不存在，无需 force push）。
- **命名约定**：新分支带 issue 号（如 `feature/123-账单筛选`）；提交遵循 Conventional Commits（type 限 feat/fix/docs/style/refactor/perf/test/build/ci/chore/revert，中文描述），一个提交一件事；禁止向共享分支 force push。
- **遗留**：`origin/main` 仍停在 b7f0827（含全部历史合并点），下次里程碑把 `develop` 用 `--no-ff` 合入 `main` 并打 tag，历史合并点保留不动。

## 14. M11 已知不足修复（2026-12-07，分支 fix/交租日生效日与附件mime探测）

- **交租日生效日口径**：新增 `domain/payment_day.dart::nextEffectiveDate`（纯 Dart，可单测），UI `_resolveEffectiveFrom` 与 `ContractRepository.nextPeriodStart` 共用；有账期取期末次日 00:00、无账期取明天 00:00，剥离 `periodEnd` 自带的 23:59:59；FEATURES.md F-01c 验收标准补明确。
- **附件 MIME 文件头探测**：`domain/attachment.dart` 新增 `attachmentMimeFromBytes(List<int> head, {String? extension})`；UI `_add()` 改为读取文件前 16 字节判定（只读首个分块，不整file载入）；魔数覆盖 PDF/JPEG/PNG/GIF/WebP/BMP/ZIP(docx,xlsx)/OLE2(doc,xls)，扩展名仅在纯文本（全字节可打印）时兜底；EXE 改名 PDF 会被识别为 octet-stream 而非误导预览。
- **测试/静态检查**：新增 `payment_day_test.dart`（4 项）、`attachment_test.dart` 扩展 5 项、`contract_repository_test.dart` 补 2 项（有/无账期 fallback）；全量 `flutter --no-version-check test --no-pub` → **190 项全通过**。M11 后续 `style` 清理把 10 条 lint info 全部消掉（异步 context 守卫、`const` 构造、`surfaceVariant` 弃用、未用 `_modeLabel`），`flutter --no-version-check analyze --no-pub` → **0 issue**。
- **文档**：DESIGN.md 规则 11/attachments 表/本节、FEATURES.md F-01c/F-05 同步。

## 15. M12 统计页全量补齐（2026-12-07，分支 feature/统计页全量补齐-F30-F35）

- **F-30 时间窗贯通**：新增 `statsWindowProvider`（StateProvider，默认 12），AppBar 下「时间窗」行 chips=近12期/近24期/全部（0）；`StatsRepository.loadBills/loadMeters` 支持 `months` 参数（<=0 全量），`limitTrendPoints` 按自然月裁剪，`_BarCard` trailing 同步显示当前窗口；纯函数可单测。
- **F-31 季度聚合**：`utilityTrend` 超过 24 期时用 `quarterlyTrend` 按 `yyyy-Qn` 聚合（求和，整季无数据保留 null 不虚增 0）；图表 X 轴标签季度显示 Qn，标题标注「按季度」。
- **F-34 异常检测**：新增 `domain/stats_engine.dart::detectAnomalies`（按 contractId|kind 分组、日期升序、第 4 期起对比前 3 期均值 ×1.5）；`BillingRepository.recentUsageAverage(contractId, kind, count:3)` 供录入页实时提示（用量 > 均值 ×1.5 显示橙色「请核对读数」）；统计页图例/数据点标 ❗。不做换季与天数归一化（v1 从简）。
- **F-35 跨合同口径**：新增 `statsScopeProvider`（current/all）+ `statsActiveContractIdProvider`（从 contracts 流取 active id）；切换按钮 `当前合同 ▾ / 全部历史 ▾`；Repository 按 contractId 过滤账单与抄表，`StatsMeter` 补 `contractId` 字段供异常分组。
- **F-32 验证**：饼图口径切换此前已实现（`_DonutCard`），本轮仅补 widget 测试钉住，无功能改动。
- **测试/静态检查**：新增 `stats_repository_test.dart`（3 项：contractId 过滤/months 窗口/抄表回填 contractId）；`stats_engine_test.dart` 补 9 项（detectAnomalies 3、quarterlyTrend 2、limitTrendPoints 2 等）；`stats_widget_test.dart` 新建（1 项：统计卡/时间窗/口径切换/空态图表，用 `tester.drag` 滚出视口外折线卡并 `findsWidgets` 兼容懒加载）。全量 `flutter --no-version-check test --no-pub` → **200 项全通过**；`flutter --no-version-check analyze --no-pub` → 0 issue。
- **已知不足**：真机逐页截图回归受 ACL 设备 `adb input tap` 限制（内容区点击无效），界面靠 widget 测试钉住。（原「点柱进明细」不足已在 M13 修复）

## 16. M13 柱状图点柱进当月明细（2026-12-07，分支 feature/F30-柱状图点柱进明细）

- **交互**：`_BarCard` 的 `BarTouchData.touchCallback` 监听 `FlTapUpEvent`，取 `touchedBarGroupIndex` 对应 `MonthlyAgg.label`（yyyy-MM），弹出 `showModalBottomSheet` 列出该月账单供选择（点击某条 → `context.push('/bills/${id}')` 进详情）。
- **纯函数**：新增 `domain/stats_engine.dart::billsOfMonth(List<StatsBill>, String label)` 按 `dueDate` 所在自然月匹配（忽略年份不同的同月），一个月多张账单（衔接合同）全部列出。
- **选型确认**：曾给出「跳列表按该月筛选 / 直接进详情 / 弹窗选账单再进详情」三方案，用户选第三（弹窗选后详情），最贴合原型 `nav('s-bill')` 且覆盖一月多账单。
- **测试/静态检查**：`stats_engine_test.dart` 补 2 项（自然月匹配含跨年同月排除、无匹配返回空）；复跑 `flutter --no-version-check test --no-pub` → **202 项全通过**，`flutter --no-version-check analyze --no-pub` → 0 issue。
- **文档**：FEATURES.md F-30 验收标准同步为弹窗选账单进详情。

## 17. F-30 弹窗 widget 测试 / 真机验证 / 底部留白修正（2026-12-07）

- **弹窗可测化**：抽取 `MonthBillsSheet`（具名 StatelessWidget，入参 label/bills/onPick，每条含 `ValueKey('bill-${id}')`），`_showMonthBills` 改用它；新增纯函数 `monthLabelAt(index, data)`（越界返回 null）承接点柱索引→月份映射，去掉 touchCallback 里的重复调用。新增 4 项测试（索引映射合法/越界、弹窗渲染标题金额已交待交、点条回传 id），全量 **206 项通过**；squash 合回 develop（d294b72）。
- **真机验证**：debug APK 真机跑通 F-30 全链路——统计页点柱 → 弹出「2026-07 账单（1 张）」→ 点账单条 → 进账单详情。本次真机 `adb input tap` 在统计页内容区**有效**（与 M12「ACL 设备内容区点击无效」的记录不同，判断为设备状态相关，非功能差异）。
- **底部遮挡成因**：Flutter `Scaffold` 的 `bottomNavigationBar`（NavigationBar 高 64）会自动为 body 预留空间，图表**不会被 tab 栏真正覆盖**；真机截图里趋势卡折线看似被切断，实为首屏视口高度不足、卡片下半在视口外，滚动即可见全。原 `ListView` 底部 padding 仅 24、卡片 padding 全 14，导致滚到末尾时最后一张卡贴边。
- **修正**：`stats_page.dart` 的 `ListView` 底部 padding 24 → 40、卡片 padding `all(14)` → `fromLTRB(14,14,14,18)`，纯粹增大留白，不改动图表尺寸/交互。

## 18. F-30 多账单月份真机验证（2026-12-07）

- **目标**：验证同月多张账单时，点柱弹窗正确列出全部账单，点其中一张进对应详情（弹窗此前仅真机验证过单账单月份）。
- **数据构造**：真机 App 数据库 `app_flutter/rentbook.sqlite3`（debug 包 `run-as` 可读）原本每月份各 1 张账单。经 `adb exec-out run-as ... cat` 拉取 → sqlite3 在 period_id=1（2026-07）追加第二张账单 id=5（total 272100 分 / pending）→ 经 `/data/local/tmp` 中转 + `run-as cp` 推回。注意：`/sdcard` 上的脚本与数据库对 run-as 身份不可读，必须走 `/data/local/tmp`。
- **验证结果**（真机 1200×2670，包 com.staryjie.rentbook）：统计页点 7 月柱 → 弹窗显示「2026-07 账单（2 张）」，两条分别 ¥2,600.00 已交 / ¥2,721.00 待交；点第二条 → 进账单详情页显示 ¥2,721.00、7 月账期、费用明细与抄表记录一致。**多账单弹窗与详情跳转真机通过**。
- **数据恢复**：验证后 force-stop App，把验证前备份的原库推回，复核账单恢复为 4 张（period 1 回到 1 张），测试数据未留在设备上。
- **截图证据**（临时目录，webp 1200×2670）：`mb_sheet2.png`（两账单弹窗）、`mb_detail2.png`（第二条详情）。

## 19. Android 正式签名配置（2026-12-07）

- **凭据位置**：keystore 与密码放在仓库外 `D:\keys\rentbook\`（`rentbook-release.jks` + `key.properties`），不入库。alias=`rentbook`，RSA 2048，有效期 10000 天，DN=`CN=RentBook, OU=Personal, O=Personal, L=Beijing, ST=Beijing, C=CN`。
- **build.gradle 改造**：`app/android/app/build.gradle` 在 `android{}` 顶部读取 `D:/keys/rentbook/key.properties`，文件存在则配 `signingConfigs.release`，`buildTypes.release.signingConfig` 按「有正式 keystore 用正式、否则回退 debug」选择——换机器/CI 无该文件时仍可构建。
- **验证**：`keytool -printcert -jarfile app-release.apk` 显示签名者 `CN=RentBook...`（非 `CN=Android Debug`），正式签名生效；release 包 29.0 MB。
- **⚠️ 签名切换的副作用**：Android 不允许不同签名的包覆盖安装（`INSTALL_FAILED_UPDATE_INCOMPATIBLE`），只能先 `adb uninstall` 再装——**卸载会清空应用数据**。本次卸载前尝试 `adb backup` 备份，但该 release 包非 debuggable 导致 `run-as` 失效、backup 需设备手动确认且未完成，设备上的演示数据（合同 M9Fill + 4 张账单）因此清空。教训：**换签名前必须先用可用手段导出数据**（debug 包可在卸载前 `run-as cat` 拉取数据库；正式包需走 App 内导出/备份功能）。
- **通知权限**：正式包首次启动弹系统通知授权框，属用户隐私决策，不代为点击。

## 20. F39/F43/F44 修复闭环（2026-12-14）

用户对「28→8 读数为何不能录」「水印看不见」「通知/换表/改价是否修复」等反馈，经复核发现多数核心修复早在 `633238c`（2026-12-07）已合入，用户测的是修复前旧包；本轮把残留问题与版本辨识一起收口。

- **F39 读数回退口径统一**：新增纯函数 `domain/billing_engine.dart::billableUsage(reading, baseline) = reading >= baseline ? reading - baseline : reading`；读数低于上期（如 28→8）按本期读数本身计费（从 0 起算），不再 `throw ArgumentError`、不再强制弹换表/估读。账单 `billing_repository::_billableUsage`、统计 `stats_repository::_usageOf`、导出、账单详情、首页、录入页全部复用同一函数；换表降为可选独立流程。测试：`billing_engine_test`（回退/常规/换表底数 0）、`billing_repository_test`（28→8 入库不抛错）、`meter_entry_test`（回退预览显示用量而非 null）。
- **F43 残留修复**：
  - 水印：`photo_watermark_service.dart` 字号按图宽自适应、`m³→m3`、黑条 ≥72px；录入预览叠加时间+读数两行；`bill_detail_page` 缩略图 `cover→contain`。`photo_watermark_service_test` 用「底部区域白色笔画像素 >50」断言钉住可读性（非仅「可解码」）。
  - 异常检测：判定收敛到 `isAbnormalUsage` 三口径纯函数（见规则 7）；此前 40000 kWh 必命中，旧版单判据在缺历史时不提示。测试 `billing_engine_test` 4 例。
  - 换表返回键：录入页入口 `context.go`（清栈）改 `context.push`（保栈），返回回录读数页；`navigation_fix_test` 加 widget 级点击返回验证。`context` 守卫 `canPop` 防重复弹。
  - 改价待生效：复核确认 `633238c` 已加 `_priceRevision` + 「当前价/下期价」双显示，本轮无需改动。
- **F44 版本号带哈希**：见 §4「版本号注入」。实现→单测→APK 内 `libapp.so` 字符串校验（确认 dart-define 真进包）→真机「我的-通用-版本」截图确认 `RentBook 1.0.0+1 · 424b51c`。过程中修复构建脚本 `-dirty` 误判（PowerShell 空 stdout falsy 坑）。
- **验证**：全量 `flutter --no-version-check test --no-pub` → **232 项全通过**；`flutter --no-version-check analyze --no-pub` → 0 issue；release 包装机 3aae1473，`build_release.ps1` 一键打包+装机。提交链 `4aac418`(F39) → `a940f83`(F43) → `424b51c`(F44)，均已合回 develop 并推送。
