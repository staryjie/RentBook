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
import '../../providers/providers.dart';

/// 提醒开关的本地存储 key（M4 用 SharedPreferences，设置页后续统一迁 app_settings KV）
const _kReminderEnabled = 'reminder.enabled';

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

  /// 弹「导出 / 备份 / 恢复」选择面板
  Future<void> _showDataSheet() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Text('📊', style: TextStyle(fontSize: 22)),
              title: const Text('导出账单 CSV'),
              subtitle: const Text('全部账单流水，Excel 可直接打开',
                  style: TextStyle(fontSize: 12)),
              onTap: () => Navigator.pop(sheetCtx, 'csv'),
            ),
            ListTile(
              leading: const Text('☁️', style: TextStyle(fontSize: 22)),
              title: const Text('备份全部数据（JSON）'),
              subtitle: const Text('12 表全量导出，可用于换机与恢复',
                  style: TextStyle(fontSize: 12)),
              onTap: () => Navigator.pop(sheetCtx, 'backup'),
            ),
            ListTile(
              leading: const Text('♻️', style: TextStyle(fontSize: 22)),
              title: const Text('从备份恢复'),
              subtitle: const Text('选择 JSON 备份文件，覆盖当前数据',
                  style: TextStyle(fontSize: 12)),
              onTap: () => Navigator.pop(sheetCtx, 'restore'),
            ),
          ],
        ),
      ),
    );
    if (action == 'csv') _exportCsv();
    if (action == 'backup') _exportBackup();
    if (action == 'restore') _confirmRestore();
  }

  /// 导出账单 CSV 并拉起分享
  Future<void> _exportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    final path = await ref.read(exportServiceProvider).exportBillsCsv();
    if (!mounted) return;
    try {
      await ref.read(exportServiceProvider).shareFile(path, subject: 'RentBook 账单导出');
      messenger.showSnackBar(SnackBar(content: Text('CSV 已生成：$path')));
    } on IOException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('导出失败：$e')));
    }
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
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              children: [
                _Group(title: '提醒', tiles: [
                  SwitchListTile(
                    secondary: const Text('⏰', style: TextStyle(fontSize: 22)),
                    title: const Text('交租提醒', style: TextStyle(fontSize: 15)),
                    subtitle: Text(
                      _enabled
                          ? '提前 7/3/1 天 · 当天 · 逾期第 1 天 · 已排 $_planCount 条'
                          : '已关闭',
                      style: TextStyle(
                          fontSize: 12,
                          color: appPalette(context, PaletteSlot.textSecondary)),
                    ),
                    value: _enabled,
                    // iOS 风格：选中轨道用主题绿色，白色滑块
                    activeColor: Colors.white,
                    activeTrackColor: RentBookColors.green,
                    onChanged: _toggle,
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
                _Group(title: '数据', tiles: [
                  _Tile(
                    icon: '📥',
                    label: '导入历史账单',
                    note: 'CSV 映射导入 / 手动补录（M7 已上线）',
                    onTap: () => context.push('/import'),
                  ),
                  _Tile(
                    icon: '☁️',
                    label: '导出与备份',
                    note: 'CSV · JSON 备份 · 恢复（M6 已上线）',
                    onTap: _showDataSheet,
                  ),
                ]),
                const _Group(title: '其他', tiles: [
                  _Tile(icon: '📄', label: '合同附件', note: '图片 / PDF 存档'),
                  _Tile(icon: 'ℹ️', label: '关于 RentBook', note: 'v1.0.0 · MIT'),
                ]),
                _Group(title: '外观', tiles: [
                  _ThemeTile(mode: ref.watch(themeModeProvider), onChanged: (m) {
                    ref.read(themeModeProvider.notifier).set(m);
                  }),
                ]),
              ],
            ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.tiles});

  final String title;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 6),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                    fontWeight: FontWeight.w600)),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            child: Column(children: tiles),
          ),
        ],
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
