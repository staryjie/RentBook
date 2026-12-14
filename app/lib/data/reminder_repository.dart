import 'package:drift/drift.dart';

import '../core/notification_service.dart';
import '../domain/reminder_engine.dart';
import 'app_database.dart';
import 'billing_repository.dart';
import 'settings_repository.dart';

/// 提醒仓库：从账期/账单推出「未来 N 期未支付账单」，生成提醒计划并统计条数。
///
/// iOS pending 通知上限 64 条 → 默认只排未来若干期，总量由 [buildPlan] 的 maxTotal 限制。
/// 档位/时刻/逾期策略由 [SettingsRepository] 注入（原型 s-remind），未注入时用默认口径。
class ReminderRepository {
  final AppDatabase _db;
  final SettingsRepository? _settings;

  ReminderRepository(this._db, {SettingsRepository? settings})
      : _settings = settings;

  /// 未来 [horizonDays] 天内、状态为 pending/upcoming/overdue 的账单摘要
  /// （交租日在账期表上：bills join billingPeriods 取 dueDate）
  Future<List<UpcomingBill>> upcomingBills({int horizonDays = 60}) async {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final horizon = dayStart.add(Duration(days: horizonDays));
    final query = _db.select(_db.bills).join([
      innerJoin(_db.billingPeriods,
          _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
    ])
      ..where(_db.bills.status.isInValues([
        BillDbStatus.pending,
        BillDbStatus.upcoming,
        BillDbStatus.overdue,
      ]))
      ..where(_db.billingPeriods.dueDate.isBiggerOrEqualValue(
              dayStart.subtract(const Duration(days: 2))) &
          _db.billingPeriods.dueDate.isSmallerOrEqualValue(horizon))
      ..orderBy([OrderingTerm.asc(_db.billingPeriods.dueDate)]);
    final rows = await query.get();
    return rows
        .map((r) => UpcomingBill(
            id: r.readTable(_db.bills).id,
            dueDate: r.readTable(_db.billingPeriods).dueDate))
        .toList();
  }

  /// 读取当前提醒配置（未注入设置仓库时用引擎默认值）
  Future<ReminderConfig> currentConfig() async {
    final s = _settings;
    if (s == null) return const ReminderConfig();
    final beforeDays = await s.getIntSet(kReminderBeforeDays);
    final hour = await s.getInt(kReminderHour);
    return ReminderConfig(
      beforeDays: beforeDays.isEmpty ? const {7, 3, 1, 0} : beforeDays,
      hour: hour >= 0 && hour <= 23 ? hour : 9,
      overdueDaily: await s.getBool(kReminderOverdueDaily),
      overdueMaxDays: await s.getInt(kReminderOverdueMaxDays),
    );
  }

  /// 生成当前时刻应排的全部提醒计划（先过滤已标记已交的账单）
  ///
  /// 总开关关闭时返回空计划；UI 侧 cancelAll 后不再 schedule。
  Future<List<ReminderPlanItem>> buildPlan({int maxTotal = 60}) async {
    final settings = _settings;
    if (settings != null && !await settings.getBool(kReminderEnabled)) {
      return <ReminderPlanItem>[];
    }
    final bills = await upcomingBills();
    return planForUpcomingBills(
      bills: bills,
      now: DateTime.now(),
      maxTotal: maxTotal,
      config: await currentConfig(),
    );
  }

  /// 当前 pending 通知条数（用于「我的-提醒设置」展示）
  Future<int> planCount() async => (await buildPlan()).length;
}

/// 统一重排提醒（冷启动 / 改租期 / 结束合同 / 设置变更 共用同一口径）。
///
/// 流程：确保未来账期 → 用最新配置生成计划 → cancelAll → scheduleAll。
/// 与 UI 层各页面的散落实现收敛到一处，避免「某处漏了 cancelAll 导致旧通知残留」。
///
/// [db]/[billing]/[reminder] 由调用方注入（便于用内存库单测重排决策）；
/// [sink] 缺省用全局单例，测试可注入假实现验证 cancel+schedule 调用。
/// 返回实际排入条数；[granted] 为 false（权限未授予）时只清空 pending，不排期。
Future<int> rescheduleReminders({
  required AppDatabase db,
  required BillingRepository billing,
  required ReminderRepository reminder,
  ReminderNotificationSink? sink,
  bool granted = true,
}) async {
  final ReminderNotificationSink svc = sink ?? NotificationService.instance;

  if (granted) {
    // 补齐未来账期，保证按最新交租日重排
    final contracts = await db.watchContracts().first;
    for (final c in contracts) {
      final id = c.id;
      if (id == null) continue;
      await billing.ensurePeriods(id);
    }
    // 账期补齐后再生成计划（新账单可能进入排期窗口）
    final plan = await reminder.buildPlan();
    await svc.cancelAll();
    await svc.scheduleAll(plan);
    return plan.length;
  }

  // 权限未授予/总开关关闭：只清空，避免旧 pending 继续送达
  await svc.cancelAll();
  return 0;
}
