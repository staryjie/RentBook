import 'package:drift/drift.dart' hide isNull;
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/domain/billing_engine.dart' show billableUsage;
import 'package:rentbook/domain/stats_engine.dart';

/// 统计仓库：把 drift 查询结果喂给纯 Dart 统计引擎
class StatsRepository {
  StatsRepository(this._db);

  final AppDatabase _db;

  /// 账单（join 账期取 dueDate）
  ///
  /// [months] 窗口月数；0 或负数 = 全部历史（不按时间过滤）。
  /// [contractId] 为空 = 全部合同；否则仅该合同（F-35 口径切换）。
  Future<List<StatsBill>> loadBills({int months = 12, int? contractId}) async {
    final query = _db.select(_db.bills).join([
      innerJoin(_db.billingPeriods, _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
    ]);
    if (months > 0) {
      final now = DateTime.now();
      final windowStart = DateTime(now.year, now.month + 1 - months);
      query.where(_db.billingPeriods.dueDate.isBiggerOrEqualValue(windowStart));
    }
    // P2 #7：未来月份账单（如误导入 2099-01）不得计入当前统计。
    // 每月 1 日零点为当月上界，DueDate 以本地时区 DateTime 存储。
    final now = DateTime.now();
    final currentMonthEnd = DateTime(now.year, now.month + 1);
    query.where(_db.billingPeriods.dueDate.isSmallerThanValue(currentMonthEnd));
    if (contractId != null) {
      query.where(_db.bills.contractId.equals(contractId));
    }
    final rows = await query.get();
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

  /// 抄表事件（含用量与当期单价）
  ///
  /// [months] 窗口月数；0 或负数 = 全部历史。[contractId] 为空 = 全部合同。
  Future<List<StatsMeter>> loadMeters({int months = 12, int? contractId}) async {
    final events = await _loadMeterRows(months, contractId);
    return [
      for (final row in events)
        StatsMeter(
          readingDate: row.readingDate,
          kind: row.kind == MeterKind.water ? 'water' : 'electricity',
          usage: _usageOf(row),
          unitPrice: await _unitPrice(row.contractId, row.kind, row.readingDate),
          contractId: row.contractId,
        ),
    ];
  }

  /// 用量推导（统一口径 F39）：
  /// * 有显式换表底数 newMeterBase（含 0）→ 一定算用量：billableUsage(reading, 底数)
  ///   底数 0 时 12.6−0=12.6，与账单 billing_repository 完全一致（审计 #1 修复）
  /// * 无底数且 previousReading==0 → 首装无基线，返回 null（M8 真机回归：不虚增）
  /// * 其余 → billableUsage(reading, previousReading)，读数回退按从 0 起算
  double? _usageOf(MeterEvent row) {
    if (row.newMeterBase != null) {
      return billableUsage(row.reading, row.newMeterBase!);
    }
    if (row.previousReading == 0) return null; // 首装无基线：无法算用量
    return billableUsage(row.reading, row.previousReading);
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

  /// 查询窗口内抄表事件；[months] <= 0 = 全部历史；[contractId] 为空 = 全部合同
  Future<List<MeterEvent>> _loadMeterRows(int months, int? contractId) {
    final query = _db.select(_db.meterEvents);
    if (months > 0) {
      final now = DateTime.now();
      final windowStart = DateTime(now.year, now.month + 1 - months);
      query.where((t) => t.readingDate.isBiggerOrEqualValue(windowStart));
    }
    if (contractId != null) {
      query.where((t) => t.contractId.equals(contractId));
    }
    return query.get();
  }
}
