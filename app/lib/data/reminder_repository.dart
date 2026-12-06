import 'package:drift/drift.dart';

import '../domain/reminder_engine.dart';
import 'app_database.dart';

/// 提醒仓库：从账期/账单推出「未来 N 期未支付账单」，生成提醒计划并统计条数。
///
/// iOS pending 通知上限 64 条 → 默认只排未来 3 期 × 5 条 = 15 条。
class ReminderRepository {
  final AppDatabase _db;
  ReminderRepository(this._db);

  /// 未来 [horizonDays] 天内、状态为 pending/upcoming/overdue 的账单摘要
  /// （交租日在账期表上：bills join billingPeriods 取 dueDate）
  Future<List<UpcomingBill>> upcomingBills({int horizonDays = 60}) async {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final horizon = dayStart.add(Duration(days: horizonDays));
    final query = _db.select(_db.bills).join([
      innerJoin(_db.billingPeriods, _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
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
            id: r.readTable(_db.bills).id, dueDate: r.readTable(_db.billingPeriods).dueDate))
        .toList();
  }

  /// 生成当前时刻应排的全部提醒计划（先过滤已标记已交的账单）
  Future<List<ReminderPlanItem>> buildPlan({int maxTotal = 60}) async {
    final bills = await upcomingBills();
    return planForUpcomingBills(bills: bills, now: DateTime.now(), maxTotal: maxTotal);
  }

  /// 当前 pending 通知条数（用于「我的-提醒设置」展示）
  Future<int> planCount() async => (await buildPlan()).length;
}
