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
  Future<List<StatsMeter>> loadMeters({int months = 12}) async {
    final now = DateTime.now();
    final windowStart = DateTime(now.year, now.month + 1 - months);
    final events = await _loadMeterRows(windowStart);
    return [
      for (final row in events)
        StatsMeter(
          readingDate: row.readingDate,
          kind: row.kind == MeterKind.water ? 'water' : 'electricity',
          // 用量 = 本期读数 − 上期读数（换表时 newMeterBase 优先作 prev）
          usage: row.reading - (row.newMeterBase ?? row.previousReading),
          unitPrice: await _unitPrice(row.contractId, row.kind, row.readingDate),
        ),
    ];
  }

  /// 该合同在抄表日生效的单价（effectiveFrom <= readingDate 最近一条）
  Future<double> _unitPrice(int contractId, MeterKind kind, DateTime at) async {
    final rows = await (_db.select(_db.priceHistory)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.effectiveFrom.isSmallerOrEqualValue(at)))
        .get();
    if (rows.isEmpty) return 0;
    rows.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    return kind == MeterKind.water ? rows.last.waterUnitPrice : rows.last.elecUnitPrice;
  }

  /// 查询窗口内抄表事件
  Future<List<MeterEvent>> _loadMeterRows(DateTime windowStart) {
    return (_db.select(_db.meterEvents)
          ..where((t) => t.readingDate.isBiggerOrEqualValue(windowStart)))
        .get();
  }
}
