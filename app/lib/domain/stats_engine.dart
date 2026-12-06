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
  });

  final DateTime readingDate;
  final String kind; // water | electricity
  final double? usage; // null = 无基线（首期/首装），不参与用量与金额
  final double unitPrice;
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

/// 按月聚合账单（dueDate 所在自然月；同月多账单合并；窗口外排除）
/// [months] 窗口大小，[today] 用于计算窗口起点。
List<MonthlyAgg> monthlyAggregate(
  List<StatsBill> bills, {
  required int months,
  required DateTime today,
}) {
  final startKey = today.year * 12 + today.month - 1 - months + 1;
  final map = <int, List<int>>{}; // key → [rent, water, elec, fixed, total]
  for (final b in bills) {
    final key = b.dueDate.year * 12 + b.dueDate.month - 1; // 0-based 月 key
    if (key < startKey) continue;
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
