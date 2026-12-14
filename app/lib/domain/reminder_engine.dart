/// 提醒引擎（纯 Dart，无 Flutter 依赖，可单测）
///
/// 多级交租提醒口径（DESIGN.md 规则 9 + 原型 s-remind）：
/// - 提前档位可配（默认 7/3/1 天 + 当天），逾期第 1 天；开启「逾期每日」后按天排至上限
/// - 触发时刻由配置决定（默认 09:00），iOS pending 通知上限 64 条 → 总量由调用方限制
/// - 通知 id = billId * 10 + index（0..9），保证全局唯一且可按账单整批撤销
/// - payload = '/bills/:billId'，点击通知深链账单详情
library;

/// 提醒类型：before = 提前提醒，overdue = 逾期提醒
enum ReminderKind { before, overdue }

/// 提醒排期参数（原型 s-remind 的可配置项）
class ReminderConfig {
  const ReminderConfig({
    this.beforeDays = const {7, 3, 1, 0}, // 0 = 交租日当天
    this.hour = 9,
    this.overdueDaily = false,
    this.overdueMaxDays = 30,
  });

  /// 提前档位（天），0 表示当天
  final Set<int> beforeDays;

  /// 通知时刻（小时，0~23）
  final int hour;

  /// 逾期是否每日提醒
  final bool overdueDaily;

  /// 逾期每日最长天数（overdueDaily=true 时生效）
  final int overdueMaxDays;
}

/// 单条提醒计划（引擎输出，由 NotificationService 落到系统通知）
class ReminderPlanItem {
  final int id;
  final int billId;

  /// 触发时刻（本地时区）
  final DateTime scheduled;
  final String title;
  final String body;
  final String payload;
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
  final DateTime dueDate;

  const UpcomingBill({required this.id, required this.dueDate});
}

DateTime _atHour(DateTime day, int hour) =>
    DateTime(day.year, day.month, day.day, hour, 0, 0);

/// 单张账单占用的通知 id 区间（billId*10 + 0..9）。
///
/// cancelForBill 与引擎排期共用此函数，保证「标记已交后精准撤销」覆盖全部可能 id，
/// 且不会误伤相邻账单（billId+1 从 *10+0 起，与上一张的 +9 不重叠）。
List<int> reminderIdsForBill(int billId) =>
    List<int>.generate(10, (i) => billId * 10 + i);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 为单张账单生成多级提醒计划。
///
/// [now] 为当前时刻；只保留触发时刻晚于 now 的条目（已过去的不补排）。
/// [config] 由设置仓库注入，缺省保持兼容的历史口径（-7/-3/-1/当天/+1，09:00）。
List<ReminderPlanItem> reminderPlanForBill({
  required int billId,
  required DateTime dueDate,
  required DateTime now,
  String billTitle = '房租账单',
  String? amountText,
  ReminderConfig config = const ReminderConfig(),
}) {
  final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
  final offsets = config.beforeDays.where((n) => n > 0).toList()
    ..sort((a, b) => b.compareTo(a)); // 提前多的排前面，保持历史 id 顺序
  final hasToday = config.beforeDays.contains(0);
  final items = <ReminderPlanItem>[];
  final amount = amountText == null ? '' : '（$amountText）';
  var index = 0;

  for (final n in offsets) {
    final day = dueDay.subtract(Duration(days: n));
    items.add(ReminderPlanItem(
      id: billId * 10 + index++,
      billId: billId,
      scheduled: _atHour(day, config.hour),
      title: '交租提醒 · $n 天后到期',
      body: '$billTitle$amount 将于 ${dueDay.month}-${dueDay.day} 到期，记得交租。',
      payload: '/bills/$billId',
      kind: ReminderKind.before,
    ));
  }

  // 交租日当天（0 档位；缺省配置包含）
  if (hasToday) {
    items.add(ReminderPlanItem(
      id: billId * 10 + index++,
      billId: billId,
      scheduled: _atHour(dueDay, config.hour),
      title: '交租提醒 · 今天到期',
      body: '$billTitle$amount 今天（${dueDay.month}-${dueDay.day}）到期，请及时交租。',
      payload: '/bills/$billId',
      kind: ReminderKind.before,
    ));
  }

  // 逾期提醒：每日模式按天排（受 id 空间 0..9 限制，最多留到 index 9）
  final overdueCount = config.overdueDaily
      ? config.overdueMaxDays.clamp(1, 10 - index)
      : 1;
  for (var d = 1; d <= overdueCount; d++) {
    final day = dueDay.add(Duration(days: d));
    final label = d == 1 ? '已逾期' : '逾期 $d 天';
    items.add(ReminderPlanItem(
      id: billId * 10 + index++,
      billId: billId,
      scheduled: _atHour(day, config.hour),
      title: '交租提醒 · $label',
      body: '$billTitle$amount 已于 ${dueDay.month}-${dueDay.day} 逾期，请尽快交租。',
      payload: '/bills/$billId',
      kind: ReminderKind.overdue,
    ));
  }

  // 只保留尚未触发过的时刻（同日设定时刻已过也算触发过）
  return items.where((it) {
    final s = it.scheduled;
    if (s.isBefore(now)) return false;
    if (_sameDay(s, now) && now.hour >= config.hour) return false;
    return true;
  }).toList();
}

/// 通知排期的最小契约（便于测试注入假实现，验证 cancel/schedule 调用）。
abstract class ReminderNotificationSink {
  Future<void> cancelAll();
  Future<void> scheduleAll(List<ReminderPlanItem> plan);
}

/// 为一批未支付账单生成提醒计划（适配 iOS 64 条 pending 上限）。
///
/// [maxPerBill] 每账单最多条数；[maxTotal] 全局上限，超出截断。
List<ReminderPlanItem> planForUpcomingBills({
  required List<UpcomingBill> bills,
  required DateTime now,
  int maxPerBill = 10,
  int maxTotal = 60,
  ReminderConfig config = const ReminderConfig(),
}) {
  final all = <ReminderPlanItem>[];
  for (final b in bills) {
    final plan = reminderPlanForBill(
      billId: b.id,
      dueDate: b.dueDate,
      now: now,
      config: config,
    );
    if (plan.length > maxPerBill) plan.removeRange(maxPerBill, plan.length);
    all.addAll(plan);
    if (all.length >= maxTotal) break;
  }
  if (all.length > maxTotal) all.removeRange(maxTotal, all.length);
  return all;
}
