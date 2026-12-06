/// 我的页 —— 提醒设置（M4 真实接线）/导入/备份/关于入口
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/notification_service.dart';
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
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
                    ),
                    value: _enabled,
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
                const _Group(title: '数据', tiles: [
                  _Tile(icon: '📥', label: '导入历史账单', note: 'CSV 映射导入 / 手动补录'),
                  _Tile(icon: '☁️', label: '备份与恢复', note: 'iCloud 自动 · JSON 手动导出'),
                ]),
                const _Group(title: '其他', tiles: [
                  _Tile(icon: '📄', label: '合同附件', note: '图片 / PDF 存档'),
                  _Tile(icon: 'ℹ️', label: '关于 RentBook', note: 'v1.0.0 · MIT'),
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
