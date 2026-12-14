/// 账期引擎 —— RentBook 核心业务规则（DESIGN.md §2.3 规则 1/2/3/6/8）
///
/// 职责：
/// * 根据合同（startDate / endDate / paymentDay / periodMode）推演账期序列
/// * anniversary：起租日推算，边界=起租日按月推进，交租日=边界前一天
/// * calendar：自然月 1 号~月末，月中起租首期/截断末期按天折算，交租日沿用 paymentDay
/// * 未传 periodMode 时保留旧混合口径（首期从合同开始日、交租日固定 paymentDay），
///   仅供历史调用/单测兼容
/// * 末账期：不超过合同结束日（结束合同后只生成到 endDate 为止）
/// * 给定某账期，按 price_history「账期起点日 <= periodStart 的最近一条」匹配价格（调价不回溯）
/// * 未计费预估口径：房租 + 已启用固定项 + 近 3 期水电均值（无历史显示 null）
///
/// 纯 Dart，无 Flutter 依赖，可单测。
library;

import 'period_mode.dart';

/// 用量口径（F39，DESIGN.md §2.3）：
/// 基线 = 换表底数(newMeterBase) ?? 上期读数(previousReading)。
/// * 读数 >= 基线 → 差值（常规）
/// * 读数 < 基线 → 视为表从 0 重新起算，按本期读数本身计费
///
/// 用户可录入任意读数（如上一期 28 m³、本期 8 m³），不再强制改数或强制走换表流程；
/// 回退时按录入值计费，避免出现负用量/负账单。此前依赖 throw ArgumentError 的拦截已移除。
double billableUsage(double reading, double baseline) =>
    reading >= baseline ? reading - baseline : reading;

/// 异常用量判定（F43，供录入页实时提示复用，纯函数可单测）：
/// 命中任一即提示（只提示不拦截）：
/// 1) 近 3 期均值 ×1.5（有历史时） 2) 上期用量 ×1.15 3) 绝对阈值兜底
bool isAbnormalUsage(double? usage, double? avg3, double? last, double absolute) {
  if (usage == null) return false;
  if (avg3 != null && avg3 > 0 && usage > avg3 * 1.5) return true;
  if (last != null && last > 0 && usage > last * 1.15) return true;
  return usage > absolute;
}

/// 账期区间（periodStart 00:00 ~ periodEnd 24:00）
class PeriodRange {
  PeriodRange({
    required this.periodStart,
    required this.periodEnd,
    required this.dueDate,
    this.isPartial = false,
  });

  /// 账期开始（上一交租日 +1 天 00:00；首期为合同开始日 00:00）
  final DateTime periodStart;

  /// 账期结束（本交租日 24:00）
  final DateTime periodEnd;

  /// 交租日（periodEnd 当天）
  final DateTime dueDate;

  /// 非整月账期（需要按天折算）；由 buildPeriods 按口径设置
  final bool isPartial;

  /// 账期天数（含首尾，非整月折算用）
  int get days => periodEnd.difference(periodStart).inDays + 1;

  @override
  String toString() =>
      'PeriodRange(${_d(periodStart)} ~ ${_d(periodEnd)}, due ${_d(dueDate)})';

  static String _d(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

/// 把日期归一化为当天 00:00（去掉时刻）
DateTime dayStart(DateTime t) => DateTime(t.year, t.month, t.day);

/// 「下个月的同一天」；目标月没有该日（如 1-31 → 2 月）时收敛到当月最后一天
DateTime addMonthsSameDay(DateTime from, int months) {
  var y = from.year;
  var m = from.month + months;
  // 归一化年月（m 可能为 0 或 13+）
  while (m > 12) {
    m -= 12;
    y += 1;
  }
  while (m < 1) {
    m += 12;
    y -= 1;
  }
  final lastDay = DateTime(y, m + 1, 0).day;
  final d = from.day > lastDay ? lastDay : from.day;
  return DateTime(y, m, d);
}

/// 推演账期序列（不写库，纯计算）
///
/// * [today] 传入 dayStart(now)；只生成 dueDate <= today+lookAheadDays 的账期
/// * [periodMode] 为 null 时沿用旧混合口径（首期 startDate，交租日 paymentDay），
///   供未迁移的历史调用/单测兼容；业务路径一律显式传入口径
/// * 两种口径都保证首期从 startDate 开始、末期不超过 endDate
List<PeriodRange> buildPeriods({
  required DateTime startDate,
  required DateTime endDate,
  required int paymentDay,
  required DateTime today,
  int lookAheadDays = 35,
  PeriodMode? periodMode,
}) {
  final start = dayStart(startDate);
  final end = dayStart(endDate);
  final limit = today.add(Duration(days: lookAheadDays));
  return switch (periodMode) {
    PeriodMode.anniversary => _anniversaryPeriods(start, end, limit),
    PeriodMode.calendar => _calendarPeriods(start, end, paymentDay, limit),
    null => _legacyPeriods(start, end, paymentDay, limit),
  };
}

/// anniversary：起租日决定边界；边界前一天交租（3.18 起租 → 4.17 交租）。
/// 用 addMonthsSameDay 处理月末收敛；仅被 endDate 截断的末期标 isPartial。
List<PeriodRange> _anniversaryPeriods(DateTime start, DateTime end, DateTime limit) {
  final periods = <PeriodRange>[];
  var periodStart = start;
  var months = 1;
  while (true) {
    final boundary = addMonthsSameDay(start, months);
    final due = boundary.subtract(const Duration(days: 1));
    final rawEnd = due.isAfter(end) ? end : due;
    periods.add(PeriodRange(
      periodStart: periodStart,
      periodEnd: DateTime(rawEnd.year, rawEnd.month, rawEnd.day, 23, 59, 59),
      dueDate: due,
      isPartial: rawEnd != due,
    ));
    if (!due.isBefore(end) || due.isAfter(limit)) break;
    periodStart = boundary;
    months++;
  }
  return periods;
}

/// calendar：账期 = 自然月 1 号~月末（首期从 startDate 起）；
/// 月中起租首期、被 endDate 截断的末期标 isPartial（按天折算）。
/// 交租日沿用 paymentDay：若当期 paymentDay 早于 periodStart 则顺延到下月。
List<PeriodRange> _calendarPeriods(
  DateTime start,
  DateTime end,
  int paymentDay,
  DateTime limit,
) {
  final periods = <PeriodRange>[];
  var monthCursor = DateTime(start.year, start.month, 1);
  var first = true;
  while (true) {
    final periodStart = first ? start : monthCursor;
    final nextMonth = DateTime(monthCursor.year, monthCursor.month + 1, 1);
    final monthEnd = nextMonth.subtract(const Duration(days: 1));
    final rawEnd = end.isBefore(monthEnd) ? end : monthEnd;
    // 自然月账期的交租日 = 账期所属月份的下一个月 paymentDay。
    // 首期 3.18~3.31 → 4.15 交租；整月 4.1~4.30 → 5.15 交租。
    // 若沿用「当月 paymentDay」，整月 4.1~4.30 会与首期同为 4.15，
    // ensurePeriods 按 dueDate 判重会漏掉整月账期，故必须取下月。
    final due = _calendarDueDate(monthCursor, paymentDay);
    periods.add(PeriodRange(
      periodStart: periodStart,
      periodEnd: DateTime(rawEnd.year, rawEnd.month, rawEnd.day, 23, 59, 59),
      dueDate: due,
      isPartial: rawEnd != monthEnd || (first && start.day > 1),
    ));
    if (!monthEnd.isBefore(end) || due.isAfter(limit)) break;
    monthCursor = nextMonth;
    first = false;
  }
  return periods;
}

/// 自然月口径的交租日：账期月份的下一个月 paymentDay（31 收敛到月末）
DateTime _calendarDueDate(DateTime periodMonthStart, int paymentDay) {
  DateTime clamped(int y, int m) {
    final last = DateTime(y, m + 1, 0).day;
    return DateTime(y, m, paymentDay > last ? last : paymentDay);
  }

  return periodMonthStart.month == 12
      ? clamped(periodMonthStart.year + 1, 1)
      : clamped(periodMonthStart.year, periodMonthStart.month + 1);
}

/// 旧混合口径（不传 periodMode 时）：首期从 startDate 起，交租日固定 paymentDay
List<PeriodRange> _legacyPeriods(
  DateTime start,
  DateTime end,
  int paymentDay,
  DateTime limit,
) {
  final periods = <PeriodRange>[];

  // 首个交租日：paymentDay 落在 startDate 当月；若该日早于 startDate，顺延下月
  var due = _firstDueDate(start, paymentDay);

  var periodStart = start;
  while (true) {
    // 账期终点=交租日当天；若交租日越过合同结束日，截到 endDate
    final periodEnd = due.isAfter(end) ? end : due;
    periods.add(PeriodRange(
      periodStart: periodStart,
      periodEnd: DateTime(periodEnd.year, periodEnd.month, periodEnd.day, 23, 59, 59),
      dueDate: due,
    ));
    if (due.isAfter(end) || !due.isBefore(end)) break; // 已覆盖到结束日
    if (due.isAfter(limit)) break; // 预生成窗口到头
    periodStart = due.add(const Duration(days: 1)); // 下一账期 = 交租日+1天
    due = addMonthsSameDay(due, 1).withDayClamped(paymentDay);
  }
  return periods;
}

/// 首个交租日
DateTime _firstDueDate(DateTime start, int paymentDay) {
  // 当月同日；月末（31）/小月按当月最后一天收敛，避免 DateTime 溢出到下个月。
  final sameMonth = start.withDayClamped(paymentDay);
  return sameMonth.isBefore(start)
      ? addMonthsSameDay(start, 1).withDayClamped(paymentDay)
      : sameMonth;
}

extension on DateTime {
  /// 同月取 paymentDay（跨月调用时保持「交租日」语义）
  DateTime withDayClamped(int day) {
    final last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > last ? last : day);
  }
}

/// 价格匹配结果
class PeriodPrice {
  PeriodPrice({
    required this.rentCents,
    required this.waterUnitPrice,
    required this.elecUnitPrice,
  });

  final int rentCents;
  final double waterUnitPrice; // 元/m³
  final double elecUnitPrice; // 元/kWh
}

/// 按账期起点日匹配价格：取 effectiveFrom <= periodStart 的最近一条（调价不回溯）
///
/// [history] 为该合同全部价格记录（任意顺序），[fallback] 为兜底（合同当前价）。
PeriodPrice matchPrice({
  required List<PriceSnapshot> history,
  required DateTime periodStart,
  required PeriodPrice fallback,
}) {
  PriceSnapshot? best;
  for (final h in history) {
    if (!dayStart(h.effectiveFrom).isAfter(dayStart(periodStart))) {
      if (best == null || h.effectiveFrom.isAfter(best.effectiveFrom)) best = h;
    }
  }
  if (best == null) return fallback;
  return PeriodPrice(
    rentCents: best.rentCents,
    waterUnitPrice: best.waterUnitPrice,
    elecUnitPrice: best.elecUnitPrice,
  );
}

/// 价格史快照（解耦 drift 行类型，供纯函数与测试使用）
class PriceSnapshot {
  PriceSnapshot({
    required this.rentCents,
    required this.waterUnitPrice,
    required this.elecUnitPrice,
    required this.effectiveFrom,
  });

  final int rentCents;
  final double waterUnitPrice;
  final double elecUnitPrice;
  final DateTime effectiveFrom;
}

/// 非整月折算：月租金 × 天数 ÷ 30（分母固定 30，DESIGN.md 规则 3）
int prorateRentCents({required int monthlyRentCents, required int days}) {
  if (days >= 30) return monthlyRentCents;
  return (monthlyRentCents * days / 30).round();
}

/// 按账期口径折算房租/固定项。
///
/// [isPartial] 由 buildPeriods 按口径设置：
/// * anniversary：完整月（即使 28/29 天）按整月收租，仅被 endDate 截断的末期折算；
/// * calendar：月中起租首期/被 endDate 截断的末期按自然日 ÷ 30 折算，整自然月不折算。
int proratePeriodCents({
  required int monthlyRentCents,
  required int days,
  required bool isPartial,
}) =>
    isPartial
        ? prorateRentCents(monthlyRentCents: monthlyRentCents, days: days)
        : monthlyRentCents;

/// 未计费预估：房租（整月口径，不折算——预估只做参考）+ 已启用固定项 + 近 3 期水电均值
///
/// 无任何历史水电时 water/elec 预估返回 null（UI 显示「—」）。
class EstimateResult {
  EstimateResult({
    required this.rentCents,
    required this.fixedCents,
    this.waterCents,
    this.elecCents,
  });

  final int rentCents;
  final int fixedCents;
  final int? waterCents;
  final int? elecCents;

  /// 预估合计（水电缺省按 0 计）
  int get totalCents => rentCents + fixedCents + (waterCents ?? 0) + (elecCents ?? 0);

  /// 是否有足够历史做水电预估
  bool get hasUtilityEstimate => waterCents != null || elecCents != null;
}

/// 近 3 期水电均值预估
///
/// [recentBills] 任意顺序；取最近 3 条已计费（非 upcoming）账单。
EstimateResult estimateUnbilled({
  required int monthlyRentCents,
  required int activeFixedCents,
  required List<UtilityPair> recentBills,
}) {
  final paid = recentBills.toList();
  final last3 = paid.length > 3 ? paid.sublist(paid.length - 3) : paid;
  if (last3.isEmpty) {
    return EstimateResult(
      rentCents: monthlyRentCents,
      fixedCents: activeFixedCents,
    );
  }
  final w = last3.map((b) => b.waterCents).toList();
  final e = last3.map((b) => b.elecCents).toList();
  int? avg(List<int> v) => v.isEmpty ? null : (v.reduce((a, b) => a + b) / v.length).round();
  return EstimateResult(
    rentCents: monthlyRentCents,
    fixedCents: activeFixedCents,
    waterCents: avg(w),
    elecCents: avg(e),
  );
}

/// 水电费用对（供均值计算）
class UtilityPair {
  UtilityPair({required this.waterCents, required this.elecCents});

  final int waterCents;
  final int elecCents;
}
