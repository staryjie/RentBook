import 'package:drift/drift.dart' hide isNull;
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/domain/stats_engine.dart';

/// 统计仓库：把 drift 查询结果喂给纯 Dart 统计引擎
class StatsRepository {
  StatsRepository(this._db);

  final AppDatabase _db;

  /// 近 [months] 个月账单（全部合同；join 账期取 dueDate）
  Future<List<StatsBill>> loadBills({int months = 12}) async {
    final now = DateTime.now();
    final windowStart = DateTime(now.year, now.month + 1 - months);
    final rows = await (_db.select(_db.bills).join([
      innerJoin(_db.billingPeriods, _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
    ])
          ..where(_db.billingPeriods.dueDate.isBiggerOrEqualValue(windowStart)))
        .get();
    // drift join 行的 getter 名 = @DataClassName（Bills 表未重命名 → row.readTableIntoBills? 
    // 实际：未指定 @DataClassName 时默认类名为表名 PascalCase 的单数形式 Bills）
    final billsRows = rows.map((row) => row.readTable(_db.bills)).toList();
    final periodRows = rows.map((row) => row.readTable(_db.billingPeriods)).toList();
    return [
      for (var i = 0; i < billsRows.length; i++)
        StatsBill(
          id: billsRows[i].id,
          contractId: billsRows[i].contractId,
          dueDate: periodRows[i].dueDate,
          rentCents: billsRows[i].rentCents,
          waterCents: billsRows[i].waterCents,
          elecCents: billsRows[i].elecCents,
          fixedCents: billsRows[i].fixedCents,
          totalCents: billsRows[i].totalCents,
          paid: billsRows[i].status == BillDbStatus.paid,
        ),
    ];
  }

  /// 近 [months] 个月抄表事件（含用量与当期单价）
  ///
  /// 用量 = 本期读数 − 上期读数（换表时 newMeterBase 优先作 prev）；
  /// previousReading == 0 且无换表底数视作「无基线」（首期/首装）→ usage
  /// 为 null，折线不画该期（真机回归 M8：07 月首期曾被当作用量 = 全读数，
  /// 折线虚增到 ¥5,935 = 读数 1075.6 × 5.5）。
  Future<List<StatsMeter>> loadMeters({int months = 12}) async {
    final now = DateTime.now();
    final windowStart = DateTime(now.year, now.month + 1 - months);
    final events = await _loadMeterRows(windowStart);
    return [
      for (final row in events)
        StatsMeter(
          readingDate: row.readingDate,
          kind: row.kind == MeterKind.water ? 'water' : 'electricity',
          usage: _usageOf(row),
          unitPrice: await _unitPrice(row.contractId, row.kind, row.readingDate),
        ),
    ];
  }

  /// 用量推导；无基线（previousReading=0 且无换表底数）返回 null
  double? _usageOf(MeterEvent row) {
    final prev = row.newMeterBase ?? row.previousReading;
    if (prev == 0) return null; // 首期无基线：无法算用量（真机回归 M8）
    return row.reading - prev;
  }

  /// 该合同在抄表日生效的单价（effectiveFrom <= readingDate 最近一条）
  ///
  /// 真机回归（M8）：合同价格史 effectiveFrom 是合同创建日，早于它的历史
  /// 抄表（导入/补录）匹配不到 → 单价回退 0，折线金额恒为 0。改为取
  /// 「effectiveFrom <= 抄表日」最近一条；一条都没有时回退到价格史最早一条
  /// （历史抄表视作按建合同时的单价计）。
  Future<double> _unitPrice(int contractId, MeterKind kind, DateTime at) async {
    final rows = await (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(contractId)))
        .get();
    if (rows.isEmpty) return 0;
    final effective = rows
        .where((r) => !r.effectiveFrom.isAfter(at))
        .toList()
      ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    final picked = effective.isNotEmpty ? effective.last : rows.first;
    return kind == MeterKind.water ? picked.waterUnitPrice : picked.elecUnitPrice;
  }

  /// 查询窗口内抄表事件
  Future<List<MeterEvent>> _loadMeterRows(DateTime windowStart) {
    return (_db.select(_db.meterEvents)
          ..where((t) => t.readingDate.isBiggerOrEqualValue(windowStart)))
        .get();
  }
}
