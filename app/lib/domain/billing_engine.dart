/// 账期引擎 —— RentBook 核心业务规则（DESIGN.md §2.3 规则 1/2/3/6/8）
///
/// 职责：
/// * 根据合同（startDate / endDate / paymentDay）推演账期序列
///   账期 = [上一交租日+1天 00:00, 本交租日 24:00]，交租日=dueDate
/// * 首个账期：periodStart = 合同开始日 00:00（首个账期可能不足整月）
/// * 末账期：不超过合同结束日（结束合同后只生成到 endDate 为止）
/// * 给定某账期，按 price_history「账期起点日 <= periodStart 的最近一条」匹配价格（调价不回溯）
/// * 未计费预估口径：房租 + 已启用固定项 + 近 3 期水电均值（无历史显示 null）
///
/// 纯 Dart，无 Flutter 依赖，可单测。
library;

/// 账期区间（periodStart 00:00 ~ periodEnd 24:00）
class PeriodRange {
  PeriodRange({
    required this.periodStart,
    required this.periodEnd,
    required this.dueDate,
  });

  /// 账期开始（上一交租日 +1 天 00:00；首期为合同开始日 00:00）
  final DateTime periodStart;

  /// 账期结束（本交租日 24:00）
  final DateTime periodEnd;

  /// 交租日（periodEnd 当天）
  final DateTime dueDate;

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
/// * 首期 periodStart = startDate 00:00；首期 dueDate = startDate 当月/次月的 paymentDay
///   （若 paymentDay < startDate.day，则首个交租日在下个月）
/// * 末期不超过 endDate：若下一交租日 > endDate，末账期 periodEnd = endDate
List<PeriodRange> buildPeriods({
  required DateTime startDate,
  required DateTime endDate,
  required int paymentDay,
  required DateTime today,
  int lookAheadDays = 35,
}) {
  final start = dayStart(startDate);
  final end = dayStart(endDate);
  final limit = today.add(Duration(days: lookAheadDays));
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
  // 当月的 paymentDay；若早于开始日（如 11-14 开始、交租日 15 号：当月 15 >= 14 ✓；
  // 但 11-20 开始、交租日 15 号：当月 15 已过 → 顺延下月）
  final sameMonth = DateTime(start.year, start.month, paymentDay);
  return sameMonth.isBefore(start) ? addMonthsSameDay(start, 1).withDayClamped(paymentDay) : sameMonth;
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
