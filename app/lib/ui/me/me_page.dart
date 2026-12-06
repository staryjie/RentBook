/// 我的页 —— 提醒设置（M4 真实接线）/导出备份（M6 真实接线）/关于入口
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/notification_service.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/billing_repository.dart';
import '../../data/reminder_repository.dart';
import '../../domain/contract.dart';
import '../../providers/providers.dart';

/// 提醒开关的本地存储 key（M4 用 SharedPreferences，设置页后续统一迁 app_settings KV）
const _kReminderEnabled = 'reminder.enabled';

/// CSV 导出范围（底部弹窗单选；对应原型 sh-export 的三个 chip）
enum _CsvExportScope {
  currentContract('当前合同全部'),
  thisYear('今年'),
  allHistory('全部历史');

  const _CsvExportScope(this.label);
  final String label;
}

/// 我的 Tab
class MePage extends ConsumerStatefulWidget {
  const MePage({super.key});

  @override
  ConsumerState<MePage> createState() => _MePageState();
}

class _MePageState extends ConsumerState<MePage> {
  bool _enabled = true;
  int _planCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// 读取开关状态与当前计划条数
  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    final enabled = sp.getBool(_kReminderEnabled) ?? true;
    var count = 0;
    if (enabled) {
      final db = ref.read(appDatabaseProvider);
      final repo = ReminderRepository(db);
      count = await repo.planCount();
    }
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _planCount = count;
      _loading = false;
    });
  }

  /// 切换提醒开关：关=撤销全部 pending；开=重建计划
  Future<void> _toggle(bool value) async {
    setState(() => _enabled = value);
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kReminderEnabled, value);
    final svc = NotificationService.instance;
    if (!value) {
      await svc.cancelAll();
    } else {
      final granted = await svc.init();
      if (!granted) {
        if (!mounted) return;
        setState(() => _enabled = false);
        await sp.setBool(_kReminderEnabled, false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('通知权限未授予，请到系统设置中开启')),
        );
        return;
      }
      final db = ref.read(appDatabaseProvider);
      final plan = await ReminderRepository(db).buildPlan();      await svc.cancelAll();
      await svc.scheduleAll(plan);
    }
    await _load();
  }

  /// 立即重排（合同/账单变化后手动触发）
  Future<void> _reschedule() async {
    final db = ref.read(appDatabaseProvider);
    final billing = BillingRepository(db);
    final contracts = await db.watchContracts().first;
    for (final c in contracts) {
      final id = c.id;
      if (id == null) continue;
      await billing.ensurePeriods(id);
    }
    final plan = await ReminderRepository(db).buildPlan();
    final svc = NotificationService.instance;
    await svc.cancelAll();
    await svc.scheduleAll(plan);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已重排 ${plan.length} 条提醒（提前 7/3/1 天 · 当天 · 逾期）')),
    );
  }

  /// 发一条立即展示的测试通知（验证权限与展示链路）
  Future<void> _testNotify() async {
    final granted = await NotificationService.instance.init();
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('通知权限未授予，请到系统设置中开启')),
      );
      return;
    }
    await NotificationService.instance.showTestNotification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('测试通知已发送（下拉通知栏查看）')),
    );
  }

  // ============ M6：导出与备份 ============

  /// 导出账单 CSV：先选范围，再生成文件并拉起分享
  Future<void> _exportCsv() async {
    final scope = await _showCsvExportSheet();
    if (scope == null || !mounted) return;

    int? contractId;
    int? year;
    switch (scope) {
      case _CsvExportScope.currentContract:
        // 合同列表流保证「进行中在前」：优先取第一份进行中合同。
        // 只有一份合同都没有时才降级为全量导出。
        final contracts = ref.read(contractsProvider).valueOrNull ?? <Contract>[];
        final active = contracts.where((c) => c.status == ContractStatus.active);
        final target = active.isNotEmpty
            ? active.first
            : (contracts.isNotEmpty ? contracts.first : null);
        contractId = target?.id;
      case _CsvExportScope.thisYear:
        year = DateTime.now().year;
      case _CsvExportScope.allHistory:
        break;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await ref.read(exportServiceProvider).exportBillsCsv(
            contractId: contractId,
            year: year,
          );
      if (!mounted) return;
      await ref
          .read(exportServiceProvider)
          .shareFile(path, subject: 'RentBook 账单导出');
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('CSV 已生成：$path')));
    } on IOException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('导出失败：$e')));
    }
  }

  /// 导出范围底部弹窗：确认返回所选范围，取消（下滑/点外部）返回 null
  Future<_CsvExportScope?> _showCsvExportSheet() {
    return showModalBottomSheet<_CsvExportScope>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var selected = _CsvExportScope.currentContract;
        return StatefulBuilder(
          builder: (sheetCtx, setState) => Container(
            decoration: BoxDecoration(
              color: appPalette(sheetCtx, PaletteSlot.card),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('导出账单 CSV',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: appPalette(sheetCtx, PaletteSlot.textPrimary))),
                const SizedBox(height: 14),
                Text('导出范围',
                    style: TextStyle(
                        fontSize: 13,
                        color: appPalette(sheetCtx, PaletteSlot.textSecondary))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final scope in _CsvExportScope.values)
                      _CsvScopeChip(
                        label: scope.label,
                        selected: selected == scope,
                        onTap: () => setState(() => selected = scope),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('包含列',
                    style: TextStyle(
                        fontSize: 13,
                        color: appPalette(sheetCtx, PaletteSlot.textSecondary))),
                const SizedBox(height: 8),
                // 当前 CSV builder 为固定列，暂无列开关：如实说明，不做假开关
                Text('CSV 固定包含：账期/分项金额/用量/单价/状态；分摊明细二期支持',
                    style: TextStyle(
                        fontSize: 12,
                        color: appPalette(sheetCtx, PaletteSlot.textSecondary))),
                const SizedBox(height: 10),
                Text('💡 UTF-8 BOM 编码，Excel 直接打开不乱码',
                    style: TextStyle(
                        fontSize: 12,
                        color: appPalette(sheetCtx, PaletteSlot.textSecondary))),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(selected),
                    child: const Text('导出'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 全量 JSON 备份并拉起分享（保存到文件/iCloud 均可）
  Future<void> _exportBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    final path = await ref.read(exportServiceProvider).exportBackup();
    if (!mounted) return;
    try {
      await ref.read(exportServiceProvider).shareFile(path, subject: 'RentBook 备份');
      messenger.showSnackBar(SnackBar(content: Text('备份已生成：$path')));
    } on IOException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('备份失败：$e')));
    }
  }

  /// 恢复前二次确认（覆盖式操作）→ 选文件 → 恢复
  Future<void> _confirmRestore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('从备份恢复？'),
        content: const Text('恢复会覆盖当前全部数据（合同/账单/抄表/分摊等），\n建议先做一次新备份。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dlgCtx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF3B30)),
            onPressed: () => Navigator.pop(dlgCtx, true),
            child: const Text('选择文件并恢复'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    final jsonPath = picked?.files.singleOrNull?.path;
    if (jsonPath == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final text = await File(jsonPath).readAsString();
      await ref.read(exportServiceProvider).restoreBackup(text);
      messenger.showSnackBar(const SnackBar(content: Text('恢复完成，数据已覆盖')));
    } on FormatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('恢复失败：${e.message}')));
    } on IOException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('恢复失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final contractsAsync = ref.watch(contractsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              children: [
                // 🔔 提醒设置
                _Group(title: '🔔 提醒设置', children: [
                  SwitchListTile(
                    secondary: const Text('⏰', style: TextStyle(fontSize: 22)),
                    title: const Text('交租提醒', style: TextStyle(fontSize: 15)),
                    subtitle: Text(
                      _enabled ? '已开启 · 已排 $_planCount 条' : '已关闭',
                      style: TextStyle(
                          fontSize: 12,
                          color: appPalette(context, PaletteSlot.textSecondary)),
                    ),
                    value: _enabled,
                    activeColor: Colors.white,
                    activeTrackColor: RentBookColors.green,
                    onChanged: _toggle,
                  ),
                  const _InfoRow(label: '逾期每日提醒', value: '最长 30 天'),
                  const _InfoRow(label: '合同到期提醒', value: '提前 30 天'),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Text('点击通知直达对应账单 · 提前 7/3/1 天 · 当天 · 逾期提醒',
                        style: TextStyle(
                            fontSize: 12,
                            color: appPalette(
                                context, PaletteSlot.textSecondary))),
                  ),
                  _Tile(
                    icon: '🔔',
                    label: '发送测试通知',
                    note: '立即展示一条，验证通知链路',
                    onTap: _testNotify,
                  ),
                  _Tile(
                    icon: '🔄',
                    label: '重新排期',
                    note: '账单变化后手动刷新提醒计划',
                    onTap: _reschedule,
                  ),
                ]),
                // 📄 合同列表（原型：进行中在前）
                _Group(title: '📄 合同', children: [
                  contractsAsync.when(
                    loading: () => const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                            child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2)))),
                    error: (e, _) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('合同加载失败：$e',
                            style: const TextStyle(fontSize: 12))),
                    data: (list) => list.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('暂无合同，去首页添加',
                                style: TextStyle(
                                    fontSize: 13, color: Color(0xFF8E8E93))))
                        : Column(
                            children: list.map((c) {
                              return _Tile(
                                icon: '🏠',
                                label: '${c.title}（${c.status.label}）',
                                note: '¥${(c.monthlyRentCents / 100).toStringAsFixed(0)}/月 · 每月 ${c.paymentDay} 日',
                                onTap: c.id == null
                                    ? null
                                    : () => context.push('/contracts/${c.id}'),
                              );
                            }).toList(),
                          ),
                  ),
                  _Tile(
                    icon: '➕',
                    label: '添加合同',
                    note: '新建一份租房合同',
                    onTap: () => context.push('/contracts/new'),
                  ),
                ]),
                // ☁️ 数据与备份
                _Group(title: '☁️ 数据与备份', children: [
                  const _InfoRow(
                      label: 'iCloud 备份',
                      value: '本地优先 · 手动备份',
                      valueColor: RentBookColors.green),
                  _Tile(
                    icon: '📥',
                    label: '导入历史账单',
                    note: 'CSV 映射导入 / 手动补录',
                    onTap: () => context.push('/import'),
                  ),
                  _Tile(
                    icon: '📊',
                    label: '导出账单 CSV',
                    note: '按范围导出，Excel 可直接打开',
                    onTap: _exportCsv,
                  ),
                  _Tile(
                    icon: '💾',
                    label: '手动备份（JSON）',
                    note: '全量导出，可用于换机与恢复',
                    onTap: _exportBackup,
                  ),
                  _Tile(
                    icon: '♻️',
                    label: '从备份恢复',
                    note: '选择 JSON 备份文件，覆盖当前数据',
                    onTap: _confirmRestore,
                  ),
                ]),
                // ⚙️ 通用
                _Group(title: '⚙️ 通用', children: [
                  _ThemeTile(mode: ref.watch(themeModeProvider), onChanged: (m) {
                    ref.read(themeModeProvider.notifier).set(m);
                  }),
                  const _InfoRow(label: '语言', value: '简体中文'),
                  const _InfoRow(label: '版本', value: 'RentBook 0.1.0'),
                ]),
              ],
            ),
    );
  }
}

/// 卡片分组（卡内标题 + 白色内容区）
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 6),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3A4454))),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            child: Column(children: children),
          ),
        ],
      );
}

/// 只读信息行：label 左 / value 右
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 15)),
            Text(value,
                style: TextStyle(
                    fontSize: 13,
                    color: valueColor ??
                        appPalette(context, PaletteSlot.textSecondary))),
          ],
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, this.note, this.onTap});

  final String icon;
  final String label;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Text(icon, style: const TextStyle(fontSize: 22)),
        title: Text(label, style: const TextStyle(fontSize: 15)),
        subtitle: note == null
            ? null
            : Text(note!, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFFC7C7CC)),
        onTap: onTap,
      );
}

/// CSV 导出范围 chip（选中实心主色，未选浅底；与账单筛选 chip 同风格）
class _CsvScopeChip extends StatelessWidget {
  const _CsvScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? RentBookColors.primary
              : appPalette(context, PaletteSlot.chipBg),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: selected
                ? Colors.white
                : appPalette(context, PaletteSlot.chipText),
          ),
        ),
      ),
    );
  }
}

/// M10 外观选择 tile：跟随系统 / 浅色 / 深色 三分段
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF98989F)
        : appPalette(context, PaletteSlot.textSecondary);
    return ListTile(
      leading: const Text('🌓', style: TextStyle(fontSize: 22)),
      title: const Text('外观', style: TextStyle(fontSize: 15)),
      subtitle: Text(
        switch (mode) {
          ThemeMode.system => '跟随系统',
          ThemeMode.light => '浅色',
          ThemeMode.dark => '深色',
        },
        style: TextStyle(fontSize: 12, color: secondary),
      ),
      trailing: SizedBox(
        width: 190,
        child: SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.auto_awesome, size: 16), label: Text('系统', style: TextStyle(fontSize: 12))),
            ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode, size: 16), label: Text('浅色', style: TextStyle(fontSize: 12))),
            ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode, size: 16), label: Text('深色', style: TextStyle(fontSize: 12))),
          ],
          selected: {mode},
          onSelectionChanged: (s) => onChanged(s.first),
          showSelectedIcon: false,
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12)),
          ),
        ),
      ),
    );
  }
}
