import 'billing_engine.dart' show isAbnormalUsage;

/// 统计引擎的纯数据输入：账单（已按合同 join 账期取 dueDate）
/// 本文件不依赖 drift/Flutter，便于单测与后续复用。
class StatsBill {
  const StatsBill({
    required this.id,
    required this.contractId,
    required this.dueDate,
    required this.rentCents,
    required this.waterCents,
    required this.elecCents,
    required this.fixedCents,
    required this.totalCents,
    required this.paid,
  });

  final int id;
  final int contractId;
  final DateTime dueDate;
  final int rentCents;
  final int waterCents;
  final int elecCents;
  final int fixedCents;
  final int totalCents;
  final bool paid;
}

/// 统计引擎的抄表输入：已经算好的单期用量（cur - prev）与单价
class StatsMeter {
  const StatsMeter({
    required this.readingDate,
    required this.kind,
    required this.usage,
    required this.unitPrice,
    this.contractId = 0,
  });

  final DateTime readingDate;
  final String kind; // water | electricity
  final double? usage; // null = 无基线（首期/首装），不参与用量与金额
  final double unitPrice;

  /// 归属合同 id（F-35 跨合同对比时按合同分组做异常检测；默认 0 兼容旧调用）
  final int contractId;
}

/// 异常点（F-34）：本期用量 > 近 3 期均值 × [factor] 时标记。
/// [baselineAvg] 为参与比较的前 3 期均值，[ratio] = usage / baselineAvg。
class AnomalyPoint {
  const AnomalyPoint({
    required this.label,
    required this.kind,
    required this.contractId,
    required this.usage,
    required this.baselineAvg,
    required this.ratio,
  });

  final String label; // yyyy-MM
  final String kind; // water | electricity
  final int contractId;
  final double usage;
  final double baselineAvg;
  final double ratio;
}

/// 异常检测（F-34 三口径，审计 #3 修复）：按 (合同, 表型) 分组、日期升序，
/// 与录入页共用同一纯函数 isAbnormalUsage（近3期均值×1.5 / 上期×1.15 / 绝对阈值）。
/// 水/电分别检测，不做换季与天数归一化（v1 从简）。无基线（usage=null）的事件跳过。
/// 从第 2 期起判断（有 last）；avg3 用前 1~3 期均值，绝对阈值按水 200/电 2000。
List<AnomalyPoint> detectAnomalies(
  List<StatsMeter> events,
) {
  const absoluteWater = 200.0;
  const absoluteElec = 2000.0;
  final groups = <String, List<StatsMeter>>{};
  for (final e in events) {
    if (e.usage == null) continue;
    final key = '${e.contractId}|${e.kind}';
    groups.putIfAbsent(key, () => <StatsMeter>[]).add(e);
  }
  final result = <AnomalyPoint>[];
  for (final group in groups.values) {
    group.sort((a, b) => a.readingDate.compareTo(b.readingDate));
    for (var i = 1; i < group.length; i++) {
      final cur = group[i];
      final window = group.sublist(i >= 3 ? i - 3 : 0, i);
      final avg = window.fold<double>(0, (s, e) => s + e.usage!) / window.length;
      final last = group[i - 1].usage!;
      final absolute = cur.kind == 'water' ? absoluteWater : absoluteElec;
      if (!isAbnormalUsage(cur.usage, avg, last, absolute)) continue;
      result.add(AnomalyPoint(
        label: _monthLabel(cur.readingDate.year * 12 + cur.readingDate.month - 1),
        kind: cur.kind,
        contractId: cur.contractId,
        usage: cur.usage!,
        baselineAvg: avg,
        ratio: avg > 0 ? cur.usage! / avg : 0,
      ));
    }
  }
  return result;
}

/// 月度聚合行（堆叠柱状图数据源）
class MonthlyAgg {
  const MonthlyAgg({
    required this.label,
    required this.rentCents,
    required this.waterCents,
    required this.elecCents,
    required this.fixedCents,
    required this.totalCents,
  });

  final String label; // yyyy-MM
  final int rentCents;
  final int waterCents;
  final int elecCents;
  final int fixedCents;
  final int totalCents;
}

/// 水电趋势行（折线图数据源）
class UtilityPoint {
  const UtilityPoint({
    required this.label,
    required this.waterUsage,
    required this.waterCents,
    required this.elecUsage,
    required this.elecCents,
  });

  final String label; // yyyy-MM
  final double? waterUsage; // m³（该月无抄表为 null）
  final double? waterCents;
  final double? elecUsage; // kWh
  final double? elecCents;
}

/// 统计卡汇总
class StatsSummary {
  const StatsSummary({
    required this.paidTotalCents,
    required this.paidCount,
    required this.unpaidCount,
  });

  final int paidTotalCents;
  final int paidCount;
  final int unpaidCount;
}

/// yyyy-MM 标签（key 为 0-based 月：y*12 + m0）
String _monthLabel(int yearMonthKey) {
  final y = yearMonthKey ~/ 12;
  final m = yearMonthKey % 12 + 1;
  return '$y-${m.toString().padLeft(2, '0')}';
}

/// 取指定 yyyy-MM 月份的账单（按 dueDate 所在自然月匹配，点柱选账单弹窗用）。
/// 一个月可能有多张账单（跨合同衔接），故返回列表。
List<StatsBill> billsOfMonth(List<StatsBill> bills, String label) => bills
    .where((b) =>
        '${b.dueDate.year}-${b.dueDate.month.toString().padLeft(2, '0')}' ==
        label)
    .toList();

/// 按月聚合账单（dueDate 所在自然月；同月多账单合并；窗口外排除）
/// [months] 窗口大小，[today] 用于计算窗口起点；<=0 = 全部历史（不设下界）。
/// 未来月份（dueDate > today 所在月）一律排除——导入 2099 等未来账期不能计入
/// 当前「近 N 期合计/月均/柱状图」（P2 审计 #7）。
List<MonthlyAgg> monthlyAggregate(
  List<StatsBill> bills, {
  required int months,
  required DateTime today,
}) {
  final thisMonthKey = today.year * 12 + today.month - 1; // 0-based 月 key
  final startKey = months <= 0 ? -1 : thisMonthKey - months + 1;
  final map = <int, List<int>>{}; // key → [rent, water, elec, fixed, total]
  for (final b in bills) {
    final key = b.dueDate.year * 12 + b.dueDate.month - 1; // 0-based 月 key
    if (key < startKey || key > thisMonthKey) continue;
    final acc = map.putIfAbsent(key, () => [0, 0, 0, 0, 0]);
    acc[0] += b.rentCents;
    acc[1] += b.waterCents;
    acc[2] += b.elecCents;
    acc[3] += b.fixedCents;
    acc[4] += b.totalCents;
  }
  final keys = map.keys.toList()..sort();
  return [
    for (final k in keys)
      MonthlyAgg(
        label: _monthLabel(k),
        rentCents: map[k]![0],
        waterCents: map[k]![1],
        elecCents: map[k]![2],
        fixedCents: map[k]![3],
        totalCents: map[k]![4],
      ),
  ];
}

/// 把月度趋势按季度聚合（F-31：超过 24 期自动调用）。
/// 季度标签用 yyyy-Qn；用量/金额按季度求和，null 点不参与求和但若整季度无数据则保留 null。
List<UtilityPoint> quarterlyTrend(List<UtilityPoint> points) {
  final buckets = <int, List<UtilityPoint>>{};
  for (final p in points) {
    final parts = p.label.split('-');
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final q = (m - 1) ~/ 3 + 1;
    buckets.putIfAbsent(y * 10 + q, () => <UtilityPoint>[]).add(p);
  }
  final keys = buckets.keys.toList()..sort();
  return [
    for (final k in keys)
      UtilityPoint(
        label: '${k ~/ 10}-Q${k % 10}',
        waterUsage: _sumOrNull(buckets[k]!.map((p) => p.waterUsage)),
        waterCents: _sumOrNull(buckets[k]!.map((p) => p.waterCents)),
        elecUsage: _sumOrNull(buckets[k]!.map((p) => p.elecUsage)),
        elecCents: _sumOrNull(buckets[k]!.map((p) => p.elecCents)),
      ),
  ];
}

/// 可空数值序列求和：全为 null 时返回 null，否则忽略 null 累加。
double? _sumOrNull(Iterable<double?> values) {
  var hasValue = false;
  var sum = 0.0;
  for (final v in values) {
    if (v != null) {
      hasValue = true;
      sum += v;
    }
  }
  return hasValue ? sum : null;
}

/// 按窗口裁剪趋势点（[months] <= 0 = 全部）。
/// 窗口起点对齐自然月，与 monthlyAggregate 一致。
List<UtilityPoint> limitTrendPoints(
  List<UtilityPoint> points, {
  required int months,
  required DateTime today,
}) {
  if (months <= 0) return points;
  final startKey = today.year * 12 + today.month - 1 - months + 1;
  return points.where((p) {
    final parts = p.label.split('-');
    final key = int.parse(parts[0]) * 12 + int.parse(parts[1]) - 1;
    return key >= startKey;
  }).toList();
}

/// 统计卡汇总（已交合计/期数、未交期数）
StatsSummary statsSummary(List<StatsBill> bills) {
  var paidTotal = 0;
  var paid = 0;
  var unpaid = 0;
  for (final b in bills) {
    if (b.paid) {
      paidTotal += b.totalCents;
      paid++;
    } else {
      unpaid++;
    }
  }
  return StatsSummary(paidTotalCents: paidTotal, paidCount: paid, unpaidCount: unpaid);
}

/// 水电趋势：抄表事件按 readingDate 所在自然月聚合（金额 = 用量×单价×100 转分）
/// 同月多条事件累加（防御性：正常每合同每月每表至多一条）。
/// 无基线的首期（usage=null）不计用量与金额；若该月全部事件都无基线，
/// 该月仍占位一个空点（label 存在、用量/金额为 null）——保持 X 轴连续，
/// 真机回归 M8：07 月首期不虚增但也不能让 X 轴从 08 月才开始。
List<UtilityPoint> utilityTrend(List<StatsMeter> events) {
  final water = <int, double?>{};
  final elec = <int, double?>{};
  final waterCents = <int, double?>{};
  final elecCents = <int, double?>{};
  for (final e in events) {
    final key = e.readingDate.year * 12 + e.readingDate.month - 1; // 0-based 月 key
    if (e.usage == null) {
      // 无基线首期：只占位，不计值
      water.putIfAbsent(key, () => null);
      elec.putIfAbsent(key, () => null);
      waterCents.putIfAbsent(key, () => null);
      elecCents.putIfAbsent(key, () => null);
      continue;
    }
    final cents = e.usage! * e.unitPrice * 100;
    if (e.kind == 'water') {
      water[key] = (water[key] ?? 0) + e.usage!;
      waterCents[key] = (waterCents[key] ?? 0) + cents;
    } else {
      elec[key] = (elec[key] ?? 0) + e.usage!;
      elecCents[key] = (elecCents[key] ?? 0) + cents;
    }
  }
  final keys = {...water.keys, ...elec.keys}.toList()..sort();
  return [
    for (final k in keys)
      UtilityPoint(
        label: _monthLabel(k),
        waterUsage: water[k],
        waterCents: waterCents[k],
        elecUsage: elec[k],
        elecCents: elecCents[k],
      ),
  ];
}
