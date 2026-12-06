/// 提醒引擎（纯 Dart，无 Flutter 依赖，可单测）
///
/// 多级交租提醒口径（DESIGN.md 规则 9）：
/// - 每账单最多 5 条：提前 7/3/1 天 + 当天 + 逾期第 1 天，触发时刻统一 09:00
/// - iOS pending 通知上限 64 条 → 只排未来若干期，总量由调用方限制
/// - 「逾期每日最长 30 天」一期先做逾期第 1 天一条（iOS 每日重复无法区分账单）
/// - 通知 id = billId * 10 + index（0..4），保证全局唯一且可按账单整批撤销
/// - payload = '/bills/:billId'，点击通知深链账单详情
library;

/// 提醒类型：before = 提前提醒，overdue = 逾期提醒
enum ReminderKind { before, overdue }

/// 单条提醒计划（引擎输出，由 NotificationService 落到系统通知）
class ReminderPlanItem {
  /// 系统通知 id（billId*10 + 序号，保证唯一且可整批撤销）
  final int id;

  /// 关联的账单 id
  final int billId;

  /// 触发时刻（本地时区，统一 09:00）
  final DateTime scheduled;

  /// 通知标题（如「交租提醒 · 7 天后到期」）
  final String title;

  /// 通知正文（金额与日期由调用方补充）
  final String body;

  /// 点击通知后的深链路由（'/bills/:id'）
  final String payload;

  /// 提醒类型（提前 / 逾期）
  final ReminderKind kind;

  const ReminderPlanItem({
    required this.id,
    required this.billId,
    required this.scheduled,
    required this.title,
    required this.body,
    required this.payload,
    required this.kind,
  });
}

/// 待排提醒的账单摘要（避免引擎直接依赖 DB 层类型）
class UpcomingBill {
  final int id;

  /// 应交日（本地日期，时分忽略）
  final DateTime dueDate;

  const UpcomingBill({required this.id, required this.dueDate});
}

/// 把时刻收敛到当天 09:00
DateTime _atNine(DateTime day) => DateTime(day.year, day.month, day.day, 9, 0, 0);

/// 判断 [a] 是否与 [b] 同一自然日
bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 为单张账单生成多级提醒计划（最多 5 条）。
///
/// [now] 为当前时刻；只保留触发时刻晚于 now 的条目（已过去的不补排）。
/// [billTitle] 用于通知文案（如「12 月账单」），缺省用「房租账单」。
List<ReminderPlanItem> reminderPlanForBill({
  required int billId,
  required DateTime dueDate,
  required DateTime now,
  String billTitle = '房租账单',
  String? amountText,
}) {
  final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
  // 5 个触发点：提前 7/3/1 天、当天、逾期第 1 天
  final offsets = <int>[7, 3, 1];
  final items = <ReminderPlanItem>[];
  final amount = amountText == null ? '' : '（$amountText）';

  for (var i = 0; i < offsets.length; i++) {
    final day = dueDay.subtract(Duration(days: offsets[i]));
    final n = offsets[i];
    items.add(ReminderPlanItem(
      id: billId * 10 + i,
      billId: billId,
      scheduled: _atNine(day),
      title: '交租提醒 · $n 天后到期',
      body: '$billTitle$amount 将于 ${dueDay.month}-${dueDay.day} 到期，记得交租。',
      payload: '/bills/$billId',
      kind: ReminderKind.before,
    ));
  }

  // 当天
  items.add(ReminderPlanItem(
    id: billId * 10 + 3,
    billId: billId,
    scheduled: _atNine(dueDay),
    title: '交租提醒 · 今天到期',
    body: '$billTitle$amount 今天（${dueDay.month}-${dueDay.day}）到期，请及时交租。',
    payload: '/bills/$billId',
    kind: ReminderKind.before,
  ));

  // 逾期第 1 天
  final overdueDay = dueDay.add(const Duration(days: 1));
  items.add(ReminderPlanItem(
    id: billId * 10 + 4,
    billId: billId,
    scheduled: _atNine(overdueDay),
    title: '交租提醒 · 已逾期',
    body: '$billTitle$amount 已于 ${dueDay.month}-${dueDay.day} 逾期，请尽快交租。',
    payload: '/bills/$billId',
    kind: ReminderKind.overdue,
  ));

  // 只保留尚未触发过的时刻（同日 09:00 且 now 已过 09:00 也算触发过）
  return items.where((it) {
    final s = it.scheduled;
    if (s.isBefore(now)) return false;
    if (_sameDay(s, now) && now.hour >= 9) return false;
    return true;
  }).toList();
}

/// 为一批未支付账单生成提醒计划（适配 iOS 64 条 pending 上限）。
///
/// [maxPerBill] 每账单最多条数；[maxTotal] 全局上限，超出截断。
List<ReminderPlanItem> planForUpcomingBills({
  required List<UpcomingBill> bills,
  required DateTime now,
  int maxPerBill = 5,
  int maxTotal = 60,
}) {
  final all = <ReminderPlanItem>[];
  for (final b in bills) {
    final plan = reminderPlanForBill(billId: b.id, dueDate: b.dueDate, now: now);
    // 每账单截断（防超发）
    if (plan.length > maxPerBill) plan.removeRange(maxPerBill, plan.length);
    all.addAll(plan);
    if (all.length >= maxTotal) break;
  }
  if (all.length > maxTotal) all.removeRange(maxTotal, all.length);
  return all;
}
