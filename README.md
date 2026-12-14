# RentBook 🏠

租客自用的房租水电记录与分析 App（Flutter）。抄表计费 → 月度账单 → 多级交租提醒 → 统计图表，一站搞定。数据本地优先、iCloud 备份，iOS 首发、架构预留 Android。

## 功能

- **抄表计费**：水/电读数录入（支持小数、读数可回退从 0 起算）、拍照水印存证、自动按账期单价生成月账单
- **合同管理**：租金/押金/交租日/水电单价与固定费用项，变更自下期生效、历史账单不回溯；租期调整、换表登记
- **提醒**：提前 1/3/7 天 + 当天 + 逾期每日多级本地通知，点击深链直达账单
- **统计分析**：月度支出堆叠柱状图、水电趋势折线、费用构成饼图、异常用量提示、跨合同口径切换
- **合租分摊**：室友手动添加，人头/比例/固定三种规则，分摊只影响「我的应付」
- **导出备份**：CSV 导出、月账单文本分享、全量 JSON 备份/恢复、iCloud 备份、合同原件导出
- **体验**：深浅主题、简体中文、空态引导

完整验收清单见 [docs/FEATURES.md](docs/FEATURES.md)，架构与规则见 [docs/DESIGN.md](docs/DESIGN.md)。

## 技术栈

Flutter · Riverpod · drift(SQLite) · go_router · fl_chart · flutter_local_notifications · image_picker + image(水印)

## 打包装机（Android）

```powershell
cd app
powershell -ExecutionPolicy Bypass -File build_release.ps1
```

脚本自动取 git 短哈希 + pubspec 版本经 `--dart-define` 注入，构建 release APK、装机到 `3aae1473` 并冷启动。装完到「我的-通用-版本」确认显示 `RentBook 1.0.0+1 · <短哈希>`，即可分辨新旧包。可用 `-Device <id>` 换设备、`-SkipInstall` 只打包不装。

> 本机环境：flutter 命令加 `--no-version-check`，pub/flutter 走清华与腾讯镜像（脚本已内置）。

## 文档

- [功能清单 · FEATURES.md](docs/FEATURES.md)
- [开发文档 · DESIGN.md](docs/DESIGN.md)
- [可点击原型](prototype/rent_app_prototype.html)（浏览器直接打开）

## 测试

```powershell
cd app
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub
```
