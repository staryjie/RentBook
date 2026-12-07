/// 提醒设置页 —— 原型 s-remind / sh-time 的真实接线（M4）
///
/// 所有设置写入 SettingsRepository（app_settings KV），每次变更后统一走
/// [_reschedule]：重算提醒计划 → 清空 pending → 按新配置重新排期。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notification_service.dart';
import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/settings_repository.dart';
import '../../providers/providers.dart';

/// 提前档位顺序（0 表示交租日当天，引擎按 0=当天处理）
const List<int> _beforeDayOptions = <int>[7, 3, 1, 0];

/// 通知时间四档（对应原型 sh-time）
const List<_HourOption> _hourOptions = <_HourOption>[
  _HourOption(8, '🕗 上午 8:00'),
  _HourOption(9, '🕘 上午 9:00（默认）'),
  _HourOption(10, '🕙 上午 10:00'),
  _HourOption(18, '🕖 傍晚 18:00'),
];

/// 统一重排：确保账期 → 读最新配置生成计划 → cancelAll → scheduleAll。
/// 返回实际排入的条数；通知权限未授予时返回 null。
Future<int?> _reschedule(WidgetRef ref) async {
  final settings = ref.read(settingsRepositoryProvider);
  final enabled = await settings.get(kReminderEnabled) != 'false';
  final service = NotificationService.instance;

  if (enabled) {
    final granted = await service.init();
    if (!granted) return null;

    // 与 me_page 原有 _reschedule 保持一致：先补齐未来账期，再生成计划。
    final db = ref.read(appDatabaseProvider);
    final contracts = await db.watchContracts().first;
    final billing = ref.read(billingRepositoryProvider);
    for (final contract in contracts) {
      final id = contract.id;
      if (id == null) continue;
      await billing.ensurePeriods(id);
    }
  }

  final plan = await ref.read(reminderRepositoryProvider).buildPlan();
  await service.cancelAll();
  if (enabled) await service.scheduleAll(plan);
  return enabled ? plan.length : 0;
}

/// 独立提醒设置页（const 构造，供 /remind 路由使用）
class RemindPage extends ConsumerStatefulWidget {
  const RemindPage({super.key});

  @override
  ConsumerState<RemindPage> createState() => _RemindPageState();
}

class _RemindPageState extends ConsumerState<RemindPage>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _busy = false;
  bool _permissionGranted = true;

  bool _enabled = true;
  Set<int> _beforeDays = const <int>{7, 3, 1, 0};
  int _hour = 9;
  bool _overdueDaily = false;
  int _overdueMaxDays = 30;
  int _expireDays = 30;
  int _planCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 从系统设置返回前台时重新检测权限，引导卡自动消失/出现。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _checkPermission();
  }

  Future<void> _checkPermission() async {
    final granted = await NotificationService.instance.hasPermission();
    if (mounted) setState(() => _permissionGranted = granted);
  }

  Future<void> _load() async {
    await _checkPermission();
    final settings = ref.read(settingsRepositoryProvider);
    final enabledRaw = await settings.get(kReminderEnabled);
    final beforeRaw = await settings.get(kReminderBeforeDays);
    final hourRaw = await settings.get(kReminderHour);
    final overdueDailyRaw = await settings.get(kReminderOverdueDaily);
    final overdueMaxRaw = await settings.get(kReminderOverdueMaxDays);
    final expireRaw = await settings.get(kContractExpireDays);

    final enabled = enabledRaw != 'false';
    var count = 0;
    if (enabled) {
      count = (await ref.read(reminderRepositoryProvider).buildPlan()).length;
    }

    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _beforeDays = _parseBeforeDays(beforeRaw);
      _hour = _parseInt(hourRaw, 9);
      _overdueDaily = overdueDailyRaw == 'true';
      _overdueMaxDays = _parseInt(overdueMaxRaw, 30).clamp(1, 30).toInt();
      _expireDays = _parseInt(expireRaw, 30).clamp(1, 90).toInt();
      _planCount = count;
      _loading = false;
    });
  }

  /// 写设置 + 重排的统一入口，避免每个控件重复一串保存/ schedular 代码。
  Future<void> _persistAndReschedule(
    Future<void> Function(SettingsRepository settings) persist, {
    String success = '设置已更新',
  }) async {
    if (_busy || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await persist(ref.read(settingsRepositoryProvider));
      final count = await _reschedule(ref);
      if (count == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('通知权限未授予，请到系统设置中开启')),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _planCount = count);
      messenger.showSnackBar(SnackBar(content: Text('$success · 当前 $count 条')));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('保存失败：$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setEnabled(bool value) async {
    setState(() => _enabled = value);
    await _persistAndReschedule(
      (settings) => settings.set(kReminderEnabled, value.toString()),
      success: value ? '交租提醒已开启' : '交租提醒已关闭',
    );
  }

  void _toggleBeforeDay(int day) {
    final next = Set<int>.from(_beforeDays);
    if (!next.remove(day)) next.add(day);
    setState(() => _beforeDays = next);
    _persistAndReschedule(
      (settings) => settings.set(
        kReminderBeforeDays,
        _beforeDayOptions.where(next.contains).join(','),
      ),
      success: '提前档位已更新',
    );
  }

  Future<void> _showTimeSheet() async {
    var selected = _hour;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final secondary = appPalette(ctx, PaletteSlot.textSecondary);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: appPalette(ctx, PaletteSlot.card),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: appPalette(ctx, PaletteSlot.border),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '通知时间',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: appPalette(ctx, PaletteSlot.textPrimary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '每日提醒统一在此时间发出',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    const SizedBox(height: 12),
                    for (final option in _hourOptions)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(option.label, style: const TextStyle(fontSize: 15)),
                        trailing: selected == option.hour
                            ? const Icon(Icons.check, color: RentBookColors.primary)
                            : null,
                        onTap: () => setSheetState(() => selected = option.hour),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(selected),
                      child: const Text('确定'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (picked == null || picked == _hour || !mounted) return;
    setState(() => _hour = picked);
    await _persistAndReschedule(
      (settings) => settings.set(kReminderHour, picked.toString()),
      success: '通知时间已更新',
    );
  }

  Future<void> _setOverdueDaily(bool value) async {
    setState(() => _overdueDaily = value);
    await _persistAndReschedule(
      (settings) => settings.set(kReminderOverdueDaily, value.toString()),
      success: value ? '逾期每日提醒已开启' : '逾期每日提醒已关闭',
    );
  }

  void _changeOverdueMax(int delta) {
    final next = (_overdueMaxDays + delta).clamp(1, 30).toInt();
    if (next == _overdueMaxDays) return;
    setState(() => _overdueMaxDays = next);
    _persistAndReschedule(
      (settings) => settings.set(kReminderOverdueMaxDays, next.toString()),
      success: '逾期提醒天数已更新',
    );
  }

  void _changeExpireDays(int delta) {
    final next = (_expireDays + delta).clamp(1, 90).toInt();
    if (next == _expireDays) return;
    setState(() => _expireDays = next);
    _persistAndReschedule(
      (settings) => settings.set(kContractExpireDays, next.toString()),
      success: '合同到期提醒已更新',
    );
  }

  Future<void> _testNotify() async {
    final granted = await NotificationService.instance.init();
    if (!granted || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('通知权限未授予，请到系统设置中开启')),
        );
      }
      return;
    }
    await NotificationService.instance.showTestNotification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('测试通知已发送（下拉通知栏查看）')),
    );
  }

  /// 引导卡：权限关闭时请求权限；iOS 被拒绝时引导去系统设置。
  Future<void> _requestPermissionFromGuide() async {
    final granted = await NotificationService.instance.requestPermission();
    if (!granted) {
      await NotificationService.instance.openSystemSettings();
    }
    await _checkPermission();
    if (granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('通知权限已开启，提醒已重新排期')),
      );
      await _manualReschedule();
    }
  }

  Future<void> _manualReschedule() => _persistAndReschedule(
        (_) async {},
        success: '已重排',
      );

  @override
  Widget build(BuildContext context) {
    // 显式 watch：SettingsRepository 由主 agent 注入，配置变更可触发本页重建。
    ref.watch(settingsRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('提醒设置')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                if (_enabled && !_permissionGranted)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Card(
                      color: const Color(0xFFFFF4E0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.notifications_off_outlined,
                                    color: Color(0xFFB26A00), size: 20),
                                SizedBox(width: 8),
                                Text('通知权限已关闭',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF8A5200))),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '交租提醒不会送达。请开启通知权限，或到系统设置 → 通知中允许 RentBook。',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF8A5200)),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : _requestPermissionFromGuide,
                                icon: const Icon(Icons.notifications_active_outlined,
                                    size: 16),
                                label: const Text('开启通知'),
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFB26A00)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                _SectionCard(title: '交租提醒', children: [
                  SwitchListTile(
                    title: const Text('总开关', style: TextStyle(fontSize: 15)),
                    subtitle: Text(
                      _enabled ? '已开启 · 当前 $_planCount 条' : '已关闭',
                      style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.textSecondary),
                      ),
                    ),
                    value: _enabled,
                    activeColor: Colors.white,
                    activeTrackColor: RentBookColors.green,
                    onChanged: _busy ? null : _setEnabled,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      '提前提醒（可多选）',
                      style: TextStyle(
                        fontSize: 13,
                        color: appPalette(context, PaletteSlot.textSecondary),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final day in _beforeDayOptions)
                          ChoiceChip(
                            label: Text(
                              day == 0 ? '交租日当天' : '提前 $day 天',
                              style: const TextStyle(fontSize: 13),
                            ),
                            selected: _beforeDays.contains(day),
                            onSelected: _busy ? null : (_) => _toggleBeforeDay(day),
                          ),
                      ],
                    ),
                  ),
                  ListTile(
                    title: const Text('通知时间', style: TextStyle(fontSize: 15)),
                    trailing: Text(
                      '${_hourLabel(_hour)} ›',
                      style: TextStyle(
                        fontSize: 13,
                        color: appPalette(context, PaletteSlot.textSecondary),
                      ),
                    ),
                    onTap: _busy ? null : _showTimeSheet,
                  ),
                ]),
                _SectionCard(title: '逾期提醒', children: [
                  SwitchListTile(
                    title: const Text('逾期后每日提醒',
                        style: TextStyle(fontSize: 15)),
                    subtitle: Text(
                      _overdueDaily ? '开启 · 最长 $_overdueMaxDays 天' : '已关闭',
                      style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.textSecondary),
                      ),
                    ),
                    value: _overdueDaily,
                    activeColor: Colors.white,
                    activeTrackColor: RentBookColors.green,
                    onChanged: _busy ? null : _setOverdueDaily,
                  ),
                  _StepperRow(
                    label: '最长天数',
                    value: '$_overdueMaxDays 天',
                    canDecrease: _overdueMaxDays > 1 && !_busy,
                    canIncrease: _overdueMaxDays < 30 && !_busy,
                    onDecrease: () => _changeOverdueMax(-1),
                    onIncrease: () => _changeOverdueMax(1),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(
                      '标记已交后自动清除所有后续逾期通知',
                      style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.textSecondary),
                      ),
                    ),
                  ),
                ]),
                _SectionCard(title: '合同到期提醒', children: [
                  _StepperRow(
                    label: '提前天数',
                    value: '$_expireDays 天',
                    canDecrease: _expireDays > 1 && !_busy,
                    canIncrease: _expireDays < 90 && !_busy,
                    onDecrease: () => _changeExpireDays(-1),
                    onIncrease: () => _changeExpireDays(1),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(
                      '可调 1~90 天',
                      style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.textSecondary),
                      ),
                    ),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Text(
                    'iOS 限制：每账单最多 5 条通知；系统 pending 上限 64 条内规划',
                    style: TextStyle(
                      fontSize: 12,
                      color: appPalette(context, PaletteSlot.textSecondary),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _testNotify,
                          icon: const Icon(Icons.notifications_active_outlined, size: 18),
                          label: const Text('测试通知'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : _manualReschedule,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('重新排期'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// 通知时间档位
class _HourOption {
  const _HourOption(this.hour, this.label);

  final int hour;
  final String label;
}

/// 设置卡片：标题 + 白色内容区
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 6),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3A4454),
              ),
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: children),
          ),
        ],
      );
}

/// 数值步进行（− 当前值 +）
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.canDecrease,
    required this.canIncrease,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String value;
  final bool canDecrease;
  final bool canIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 15)),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline, size: 22),
            onPressed: canDecrease ? onDecrease : null,
          ),
          SizedBox(
            width: 56,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: appPalette(context, PaletteSlot.textSecondary),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline, size: 22),
            onPressed: canIncrease ? onIncrease : null,
          ),
        ],
      ),
    );
  }
}

Set<int> _parseBeforeDays(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return const <int>{7, 3, 1, 0};
  }
  return raw
      .split(',')
      .map((part) => int.tryParse(part.trim()))
      .whereType<int>()
      .where(_beforeDayOptions.contains)
      .toSet();
}

int _parseInt(String? raw, int fallback) => int.tryParse(raw ?? '') ?? fallback;

String _hourLabel(int hour) => switch (hour) {
      8 => '上午 8:00',
      10 => '上午 10:00',
      18 => '傍晚 18:00',
      _ => '上午 9:00',
    };
