/// 账单业务层 —— 账期生成 / 账单生成 / 状态流转 / 补录重算（DESIGN.md §2.3）
///
/// 状态机：period generated=false 时 UI 显示「未计费」占位（不落 bills 表）；
/// generateBill 后 status=pending → markPaid → paid；pending 且过期由视图层换算为 overdue 展示。
///
/// 约定：
/// * 金额整型「分」；水电费 = 用量 × 单价，四舍五入到分
/// * 调价不回溯：按账期起点日匹配 price_history（billing_engine.matchPrice）
/// * 非整月折算：由账期 isPartial 标记决定（按 periodMode 生成），房租/固定项 × 天数 ÷ 30
/// * 补录/修正抄表 → 重算当期账单（update，不重复计费）
library;

import 'package:drift/drift.dart';

import 'app_database.dart';
import '../domain/billing_engine.dart';
import '../domain/split_engine.dart';

/// 账单 + 账期 + 合同标题的视图模型（列表/详情共用）
class BillView {
  BillView({
    required this.bill,
    required this.periodStart,
    required this.periodEnd,
    required this.dueDate,
    required this.contractTitle,
    this.isPartial = false,
  });

  final Bill bill;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime dueDate;
  final String contractTitle;

  /// F-15 非整月账期（首期/衔接期，天数 < 30）
  final bool isPartial;

  /// 展示状态：pending 且已过交租日 → overdue（不回写数据库）
  BillDbStatus get displayStatus {
    if (bill.status == BillDbStatus.pending &&
        dayStart(dueDate).isBefore(dayStart(DateTime.now()))) {
      return BillDbStatus.overdue;
    }
    return bill.status;
  }

  /// 明细合计（不含调整项）
  int get subtotalCents =>
      bill.rentCents + bill.waterCents + bill.elecCents + bill.fixedCents;
}

/// 账单业务仓库（持有 AppDatabase，不继承——避免触发默认文件库初始化）
class BillingRepository {
  BillingRepository(this._db);

  final AppDatabase _db;

  /// 底层数据库（UI 层偶需直接查询不在 repo API 内的表时使用）
  AppDatabase get db => _db;

  /// 合同 → 价格历史快照（currentUnitPrice 的内存缓存，loadPrices 填充）
  final Map<int, List<PriceSnapshot>> _priceCache = {};

  /// 预载某合同的价格历史进内存缓存（录读数页打开时调用）
  Future<void> loadPrices(int contractId) async {
    final rows = await (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(contractId)))
        .get();
    _priceCache[contractId] = rows
        .map((r) => PriceSnapshot(
              rentCents: r.monthlyRentCents,
              waterUnitPrice: r.waterUnitPrice,
              elecUnitPrice: r.elecUnitPrice,
              effectiveFrom: r.effectiveFrom,
            ))
        .toList();
  }

  // ============ 账期 ============

  /// 幂等生成缺失账期（到期日 <= today + [lookAheadDays]），返回新增条数
  ///
  /// 以 dueDate 判重：已有同 dueDate 账期则跳过。
  Future<int> ensurePeriods(int contractId, {int lookAheadDays = 35}) async {
    final contract = await (_db.select(_db.contracts)
          ..where((t) => t.id.equals(contractId)))
        .getSingleOrNull();
    if (contract == null || contract.status == ContractDbStatus.ended) return 0;

    final periods = buildPeriods(
      startDate: contract.startDate,
      endDate: contract.endDate,
      paymentDay: contract.paymentDay,
      periodMode: contract.periodMode,
      today: dayStart(DateTime.now()),
      lookAheadDays: lookAheadDays,
    );

    final existing = await (_db.select(_db.billingPeriods)
          ..where((t) => t.contractId.equals(contractId)))
        .get();
    final knownDue = existing.map((p) => dayStart(p.dueDate)).toSet();

    var created = 0;
    for (final pr in periods) {
      if (knownDue.contains(dayStart(pr.dueDate))) continue;
      await _db.into(_db.billingPeriods).insert(BillingPeriodsCompanion.insert(
            contractId: contractId,
            periodStart: pr.periodStart,
            periodEnd: pr.periodEnd,
            dueDate: pr.dueDate,
            // F-15：非整月标志（由口径决定：anniversary 仅截断末期 / calendar 首期+截断末期）
            isPartial: Value(pr.isPartial),
          ));
      created++;
    }
    return created;
  }

  /// 当前账期（today ∈ [periodStart, periodEnd]），无则取最近的未来账期
  Future<BillingPeriod?> currentPeriod(int contractId) async {
    final now = DateTime.now();
    final all = await (_db.select(_db.billingPeriods)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.asc(t.periodStart)]))
        .get();
    for (final p in all) {
      if (!now.isBefore(p.periodStart) && !now.isAfter(p.periodEnd)) return p;
    }
    // 不在任何账期内（如刚创建、账期未到）：取第一个未来账期
    for (final p in all) {
      if (p.periodStart.isAfter(now)) return p;
    }
    return null;
  }

  // ============ 账单生成 ============

  /// 为账期生成账单（幂等：已有则重算更新），返回账单 id
  ///
  /// * 房租：按账期起点日匹配价格；isPartial 的账期按天数折算
  /// * 水电：取 readingDate ∈ [periodStart, periodEnd] 的最近一条抄表，无则 0
  /// * 固定项：effectiveFrom <= periodStart 且 active 的合计
  Future<int> generateBill(int periodId) async {
    final period = await (_db.select(_db.billingPeriods)
          ..where((t) => t.id.equals(periodId)))
        .getSingle();
    final contract = await (_db.select(_db.contracts)
          ..where((t) => t.id.equals(period.contractId)))
        .getSingle();

    // 1. 价格匹配（调价不回溯）
    final history = await (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(period.contractId)))
        .get();
    final price = matchPrice(
      history: history
          .map((h) => PriceSnapshot(
                rentCents: h.monthlyRentCents,
                waterUnitPrice: h.waterUnitPrice,
                elecUnitPrice: h.elecUnitPrice,
                effectiveFrom: h.effectiveFrom,
              ))
          .toList(),
      periodStart: period.periodStart,
      fallback: PeriodPrice(
        rentCents: contract.monthlyRentCents,
        waterUnitPrice: 0,
        elecUnitPrice: 0,
      ),
    );

    // 2. 房租（按口径标记折算，分母固定 30；整月即使 28/29 天也不折算）
    final days = period.periodEnd.difference(period.periodStart).inDays + 1;
    final rentCents = proratePeriodCents(
      monthlyRentCents: price.rentCents,
      days: days,
      isPartial: period.isPartial,
    );

    // 3. 水电（账期内最近一条抄表）；单价「元」→「分」乘 100 保留精度
    final water = await _meterInPeriod(period.contractId, MeterKind.water,
        period.periodStart, period.periodEnd);
    final elec = await _meterInPeriod(period.contractId, MeterKind.electricity,
        period.periodStart, period.periodEnd);
    // 换表口径（与 stats_repository._usageOf 一致）：newMeterBase 优先作基线。
    // 此前直接用 previousReading，换表后（如新表读数 12.6、底数 0、旧表止数 1075.6）
    // 会算成 12.6-1075.6 的负用量，账单金额完全错误。
    final waterCents = water == null
        ? 0
        : (_billableUsage(water) * price.waterUnitPrice * 100)
            .round();
    final elecCents = elec == null
        ? 0
        : (_billableUsage(elec) * price.elecUnitPrice * 100)
            .round();

    // 4. 固定项（已启用 + 已生效）；F-15：非整月按天折算，分母固定 30
    final fees = await (_db.select(_db.fixedFees)
          ..where((t) =>
              t.contractId.equals(period.contractId) & t.active.equals(true)))
        .get();
    final fixedCents = fees
        .where((f) => !dayStart(f.effectiveFrom).isAfter(dayStart(period.periodStart)))
        .fold(
          0,
          (sum, f) => sum +
              proratePeriodCents(
                monthlyRentCents: f.amountCents,
                days: days,
                isPartial: period.isPartial,
              ),
        );

    final total = rentCents + waterCents + elecCents + fixedCents; // adjust 由调整接口维护

    // 5. 幂等 upsert
    final existingBill = await (_db.select(_db.bills)
          ..where((t) => t.periodId.equals(periodId)))
        .getSingleOrNull();

    if (existingBill == null) {
      final id = await _db.into(_db.bills).insert(BillsCompanion.insert(
            contractId: period.contractId,
            periodId: periodId,
            rentCents: rentCents,
            waterCents: Value(waterCents),
            elecCents: Value(elecCents),
            fixedCents: Value(fixedCents),
            totalCents: total,
            status: BillDbStatus.pending,
          ));
      await (_db.update(_db.billingPeriods)..where((t) => t.id.equals(periodId)))
          .write(const BillingPeriodsCompanion(generated: Value(true)));
      await _rebuildSplits(contract, id, waterCents, elecCents);
      return id;
    }

    // 重算：保留 status/adjustCents/payMethod 等用户数据
    await (_db.update(_db.bills)..where((t) => t.id.equals(existingBill.id))).write(
      BillsCompanion(
        rentCents: Value(rentCents),
        waterCents: Value(waterCents),
        elecCents: Value(elecCents),
        fixedCents: Value(fixedCents),
        totalCents: Value(total + existingBill.adjustCents),
      ),
    );
    await (_db.update(_db.billingPeriods)..where((t) => t.id.equals(periodId)))
        .write(const BillingPeriodsCompanion(generated: Value(true)));
    await _rebuildSplits(contract, existingBill.id, waterCents, elecCents);
    return existingBill.id;
  }

  /// 按当前分摊规则重算该账单的 splits 快照（整租/无规则则清空）
  Future<void> _rebuildSplits(
      ContractRow contract, int billId, int waterCents, int elecCents) async {
    await (_db.delete(_db.billSplits)..where((t) => t.billId.equals(billId))).go();
    if (contract.rentMode == RentMode.whole) return;
    final rules = await (_db.select(_db.splitRules)
          ..where((t) => t.contractId.equals(contract.id)))
        .get();
    if (rules.isEmpty) return;
    for (final kind in SplitKind.values) {
      final kindRules = rules.where((r) => r.kind == kind).toList();
      if (kindRules.isEmpty) continue;
      final total = kind == SplitKind.water ? waterCents : elecCents;
      final allocations = allocateSplit(
        totalCents: total,
        rules: kindRules
            .map((r) => SplitRuleInput(
                  roommateId: r.roommateId,
                  mode: r.mode,
                  ratio: r.ratio,
                  fixedCents: r.fixedCents,
                ))
            .toList(),
      );
      for (final a in allocations) {
        await _db.into(_db.billSplits).insert(BillSplitsCompanion.insert(
              billId: billId,
              roommateId: a.roommateId,
              kind: kind,
              amountCents: a.amountCents,
            ));
      }
    }
  }

  /// 交租日/租期调整后收回未来未收账期并重算（原型 sh-payday/sh-term）
  ///
  /// 只收回 periodStart ≥ 今天 且账单未支付（upcoming/pending）的账期；
  /// 已交/逾期账单历史不回溯。随后 ensurePeriods 按新交租日重建。
  Future<int> recalcFutureBills(int contractId) async {
    final from = dayStart(DateTime.now());
    final periods = await (_db.select(_db.billingPeriods)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.asc(t.periodStart)]))
        .get();
    var removed = 0;
    for (final p in periods) {
      if (p.periodStart.isBefore(from)) continue;
      final bills = await (_db.select(_db.bills)
            ..where((t) => t.periodId.equals(p.id)))
          .get();
      final canReset = bills.isEmpty ||
          bills.every((b) =>
              b.status == BillDbStatus.upcoming || b.status == BillDbStatus.pending);
      if (!canReset) continue;
      for (final b in bills) {
        await (_db.delete(_db.billSplits)..where((t) => t.billId.equals(b.id))).go();
        await (_db.delete(_db.bills)..where((t) => t.id.equals(b.id))).go();
      }
      await (_db.delete(_db.billingPeriods)..where((t) => t.id.equals(p.id))).go();
      removed++;
    }
    await ensurePeriods(contractId);
    return removed;
  }

  /// 计费用量口径：换表时以新表底数为基线，否则以上期读数为基线。
  ///
  /// 与统计仓库用量口径的唯一区别是不把「基线 0」当无基线——
  /// 账单侧换表后首段用量本就应从底数 0 起算（如 12.6 − 0 = 12.6）。
  /// 读数小于基线时按 billableUsage 从 0 起算（F39：不再强制改数/换表）。
  double _billableUsage(MeterEvent m) =>
      billableUsage(m.reading, m.newMeterBase ?? m.previousReading);

  /// 指定时间范围内最近一条指定类型抄表（readingDate 相同时按 createdAt、id 倒序取最新）
  ///
  /// 供两处使用：①generateBill 按账期区间取计费口径；②recordMeterEvent
  /// 按录入日所在账期判断「修正=替换」；③录读数页判断当期是否已录入（显示「修正」）。
  Future<MeterEvent?> _meterInPeriod(
      int contractId, MeterKind kind, DateTime start, DateTime end) async {
    final rows = await (_db.select(_db.meterEvents)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.kind.equalsValue(kind) &
              t.readingDate.isBetweenValues(start, end))
          ..orderBy([
            (t) => OrderingTerm.desc(t.readingDate),
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id), // 同秒插入取后一条（时间戳秒级精度）
          ]))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// 录入日所在的账期（recordMeterEvent 修正语义用；无账期返回 null）
  Future<BillingPeriod?> _periodCovering(int contractId, DateTime date) async {
    final rows = await (_db.select(_db.billingPeriods)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.periodStart.isSmallerOrEqualValue(date) &
              t.periodEnd.isBiggerOrEqualValue(date)))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// 录读数页可见的账期抄表查询：当期账期内某表型的最近一条（无则 null）
  ///
  /// UI 用它判断「当期已录入 → 本次保存为修正替换」并展示基线口径。
  Future<MeterEvent?> meterInCurrentPeriod(
      int contractId, MeterKind kind) async {
    final period = await currentPeriod(contractId);
    if (period == null) return null;
    return _meterInPeriod(
        contractId, kind, period.periodStart, period.periodEnd);
  }

  // ============ 抄表 ============

  /// 录入抄表（水/电），并重算覆盖当期的账单；返回 meter_event id
  ///
  /// 校验：新读数 < 上期读数 → 抛 [ArgumentError]（换表用 newMeterBase 语义，另行处理）。
  ///
  /// 修正语义（2026-12-06 bug 修复）：录入日所在账期内同一表型若已存在抄表
  /// （录错后重录，含跨天修正），本次录入为「替换」——UPDATE 已有行（更新
  /// reading，保留原 previousReading 账期基线），而不是追加新行导致旧值参与计费。
  Future<int> recordMeterEvent({
    required int contractId,
    required MeterKind kind,
    required double reading,
    required double previousReading,
    double? newMeterBase,
    DateTime? readingDate,
    String? photoPath,
    String? note,
    bool isEstimate = false,
  }) async {
    final date = dayStart(readingDate ?? DateTime.now());

    // 录入日所在账期内已有同表型抄表 → 修正=替换（UPDATE，基线不变）；
    // 按账期查重而非按同一天，覆盖「昨天录错今天改」的跨天修正场景
    final period = await _periodCovering(contractId, date);
    final existing = period == null
        ? null
        : await _meterInPeriod(
            contractId, kind, period.periodStart, period.periodEnd);
    if (existing != null) {
      // F39：读数低于基线不再拒绝——按 billableUsage 从 0 起算
      await (_db.update(_db.meterEvents)
            ..where((t) => t.id.equals(existing.id)))
          .write(MeterEventsCompanion(
        reading: Value(reading),
        // 换表底数一旦登记，普通录数/修正不得清掉（absent = 保持原值）
        newMeterBase: newMeterBase == null
            ? const Value.absent()
            : Value(newMeterBase),
        photoPath: photoPath == null ? const Value.absent() : Value(photoPath),
        note: note == null ? const Value.absent() : Value(note),
        // 估读→真实修正时必须翻转回 false；普通修正传 false 也保持真实态
        isEstimate: Value(isEstimate),
      ));
      await recalcCurrentBill(contractId);
      return existing.id;
    }

    // 账期内首条抄表 → 正常追加（previousReading 即账期基线）
    // F39：读数回退（如 28→8）不再拒绝，按 billableUsage 从 0 起算
    final id = await _db.into(_db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: contractId,
          kind: kind,
          reading: reading,
          previousReading: previousReading,
          newMeterBase: Value(newMeterBase),
          readingDate: date,
          photoPath: Value(photoPath),
          note: Value(note),
          isEstimate: Value(isEstimate),
        ));
    await recalcCurrentBill(contractId);
    return id;
  }

  /// 为已存在的抄表事件附加照片：写 meter_photos 行并回写 photo_path。
  ///
  /// [filePath] 为水印照片的绝对路径；[takenAt] 拍摄时间（相册图无拍摄时间时传录入时间）；
  /// [watermark] 水印参数快照（JSON），如 {"time":true,"reading":true,"location":false}。
  Future<void> attachPhoto({
    required int meterEventId,
    required String filePath,
    required DateTime takenAt,
    String? watermark,
  }) async {
    await _db.into(_db.meterPhotos).insert(MeterPhotosCompanion.insert(
          meterEventId: meterEventId,
          filePath: filePath,
          takenAt: takenAt,
          watermarkJson: Value(watermark),
        ));
    await (_db.update(_db.meterEvents)
          ..where((t) => t.id.equals(meterEventId)))
        .write(MeterEventsCompanion(photoPath: Value(filePath)));
  }

  /// 重算当期账单（补录/修正入口）
  ///
  /// 无已生成账单时：对当期调 [generateBill] 生成首张账单（录读数即出账，
  /// 与录读数页「保存后自动并入当前账单」文案一致）。此前为 no-op，
  /// 导致录读数后永远不出账单（真机冒烟发现的 bug）。
  ///
  /// 期次缺失兜底（2026-12-06 真机回归发现的 bug）：期次生成此前只挂在
  /// 启动 bootstrap（通知权限授权才有）与「我的」页手动入口——新建合同后
  /// 立刻录读数时 billing_periods 为空 → currentPeriod=null → 本方法静默
  /// 返回，账单永远不出。现改为：无期次先 [ensurePeriods] 幂等补生成再重算。
  Future<void> recalcCurrentBill(int contractId) async {
    var period = await currentPeriod(contractId);
    if (period == null) {
      await ensurePeriods(contractId);
      period = await currentPeriod(contractId);
    }
    if (period == null) return;
    // bills.periodId 唯一（幂等 upsert 依赖），首张与重算都是 generateBill
    await generateBill(period.id);
  }

  // ============ 查询 ============

  /// 账单列表（联账期+合同标题），可选按合同/状态过滤，交租日倒序
  Stream<List<BillView>> watchBills({int? contractId, List<BillDbStatus>? statuses}) {
    final query = _db.select(_db.bills).join([
      innerJoin(_db.billingPeriods, _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
      innerJoin(_db.contracts, _db.contracts.id.equalsExp(_db.bills.contractId)),
    ]);
    if (contractId != null) {
      query.where(_db.bills.contractId.equals(contractId));
    }
    if (statuses != null && statuses.isNotEmpty) {
      // overdue 是展示态（pending+过期），数据库层只存 upcoming/pending/paid
      final dbStatuses = statuses.toSet()..remove(BillDbStatus.overdue);
      final wantOverdue = statuses.contains(BillDbStatus.overdue);
      if (dbStatuses.isEmpty && !wantOverdue) return const Stream.empty();
      final exprs = <Expression<bool>>[
        if (dbStatuses.isNotEmpty)
          _db.bills.status.isIn(dbStatuses.map((s) => s.name).toList()),
        if (wantOverdue)
          _db.bills.status.equals(BillDbStatus.pending.name) &
              _db.billingPeriods.dueDate.isSmallerThanValue(dayStart(DateTime.now())),
      ];
      query.where(exprs.reduce((a, b) => a | b));
    }
    query.orderBy([OrderingTerm.desc(_db.billingPeriods.dueDate)]);

    return query
        .watch()
        .map((rows) => rows.map((r) {
              final bill = r.readTable(_db.bills);
              final period = r.readTable(_db.billingPeriods);
              final contract = r.readTable(_db.contracts);
              return BillView(
                bill: bill,
                periodStart: period.periodStart,
                periodEnd: period.periodEnd,
                dueDate: period.dueDate,
                contractTitle: contract.title,
                isPartial: period.isPartial,
              );
            }).toList());
  }

  /// 账单详情（含账期）
  Future<BillView?> getBillView(int billId) async {
    final row = await (_db.select(_db.bills).join([
      innerJoin(_db.billingPeriods, _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
      innerJoin(_db.contracts, _db.contracts.id.equalsExp(_db.bills.contractId)),
    ])..where(_db.bills.id.equals(billId)))
        .getSingleOrNull();
    if (row == null) return null;
    final bill = row.readTable(_db.bills);
    final period = row.readTable(_db.billingPeriods);
    final contract = row.readTable(_db.contracts);
    return BillView(
      bill: bill,
      periodStart: period.periodStart,
      periodEnd: period.periodEnd,
      dueDate: period.dueDate,
      contractTitle: contract.title,
      isPartial: period.isPartial,
    );
  }

  /// 按账期取已生成账单（无则 null）
  Future<BillView?> getBillViewByPeriod(int periodId) async {
    final row = await (_db.select(_db.bills).join([
      innerJoin(_db.billingPeriods, _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
      innerJoin(_db.contracts, _db.contracts.id.equalsExp(_db.bills.contractId)),
    ])..where(_db.bills.periodId.equals(periodId)))
        .getSingleOrNull();
    if (row == null) return null;
    final bill = row.readTable(_db.bills);
    final period = row.readTable(_db.billingPeriods);
    final contract = row.readTable(_db.contracts);
    return BillView(
      bill: bill,
      periodStart: period.periodStart,
      periodEnd: period.periodEnd,
      dueDate: period.dueDate,
      contractTitle: contract.title,
      isPartial: period.isPartial,
    );
  }

  /// 账单对应的抄表记录（水/电各一条）
  Future<List<MeterEvent>> billMeters(BillView view) {
    return (_db.select(_db.meterEvents)
          ..where((t) =>
              t.contractId.equals(view.bill.contractId) &
              t.readingDate.isBetweenValues(view.periodStart, view.periodEnd))
          ..orderBy([(t) => OrderingTerm.asc(t.kind)]))
        .get();
  }

  /// 指定合同最近一条指定类型的抄表（不限账期，供录读数页显示"上期读数"）
  ///
  /// F-10/F-11 用户定案「估读不推进基线」：估读行（is_estimate=true）只参与
  /// 本期账单金额，不能当下期基线，否则误差会逐月累积。故此处过滤估读行。
  ///
  /// 注意：同一天可能有多条抄表（补录/修正），不能 getSingleOrNull（多行会抛
  /// StateError: Too many elements）；readingDate 相同（dayStart 同值）时按
  /// createdAt、id 倒序兜底，保证取到最新一条。
  Future<MeterEvent?> latestMeter(int contractId, MeterKind kind) async {
    final rows = await (_db.select(_db.meterEvents)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.kind.equalsValue(kind) &
              t.isEstimate.equals(false))
          ..orderBy([
            (t) => OrderingTerm.desc(t.readingDate),
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id), // 同秒插入取后一条（时间戳秒级精度）
          ]))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// 当前生效单价（元/单位；无价格历史时返回 0，页面显示为待设置）
  double currentUnitPrice(int contractId, MeterKind kind) {
    // M2 简化：seed 建合同即写入一份价格历史，取 effectiveFrom 最早的一条；
    // M3 换价 UI 时改为 matchPrice(periodStart) 口径。
    final list = _priceCache[contractId];
    if (list == null || list.isEmpty) return 0;
    final matched = list.toList()
      ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    return kind == MeterKind.water
        ? matched.first.waterUnitPrice
        : matched.first.elecUnitPrice;
  }

  /// 指定合同、指定表型、id 小于 [beforeId] 的最近一条抄表（首页异常检测用）
  ///
  /// F-10/F-11：同样排除估读行，异常对比只用真实读数。
  Future<MeterEvent?> meterBefore(
      int contractId, MeterKind kind, int beforeId) async {
    final rows = await (_db.select(_db.meterEvents)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.kind.equalsValue(kind) &
              t.isEstimate.equals(false) &
              t.id.isSmallerOrEqualValue(beforeId - 1))
          ..orderBy([
            (t) => OrderingTerm.desc(t.readingDate),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// 近 N 期真实用量均值（F-34 录入页实时异常对比用）。
  /// 排除估读行；用量口径与抄表事件一致：reading - (newMeterBase ?? previousReading)。
  /// 换表首期 newMeterBase 有值但 reading == newMeterBase 时用量 0，不参与均值。
  Future<double?> recentUsageAverage(
    int contractId,
    MeterKind kind, {
    int count = 3,
  }) async {
    final rows = await (_db.select(_db.meterEvents)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.kind.equalsValue(kind) &
              t.isEstimate.equals(false))
          ..orderBy([
            (t) => OrderingTerm.desc(t.readingDate),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(count))
        .get();
    final usages = <double>[];
    for (final r in rows) {
      // 统一口径（审计 #2 修复）：
      // * 有显式换表底数（含 0）→ billableUsage(reading, 底数)，底数 0 时按读数本身算
      // * 无底数且 previousReading<=0 → 首装无基线，跳过
      // * 读数回退（如 140→8）→ billableUsage 从 0 起算记 8，不再被原始减法丢弃
      final double? base;
      if (r.newMeterBase != null) {
        base = r.newMeterBase;
      } else if (r.previousReading > 0) {
        base = r.previousReading;
      } else {
        base = null;
      }
      if (base == null) continue;
      final usage = billableUsage(r.reading, base);
      if (usage > 0) usages.add(usage);
    }
    if (usages.isEmpty) return null;
    return usages.reduce((a, b) => a + b) / usages.length;
  }

  /// 上一期真实用量（F-34 录入页实时异常对比：本期用量 > 上期用量 ×1.15）。
  /// 口径与 recentUsageAverage 一致：reading - (newMeterBase ?? previousReading)，
  /// 基线为 0 或用量非正时视为无有效历史，返回 null。
  Future<double?> lastUsage(int contractId, MeterKind kind) async {
    final rows = await (_db.select(_db.meterEvents)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.kind.equalsValue(kind) &
              t.isEstimate.equals(false))
          ..orderBy([
            (t) => OrderingTerm.desc(t.readingDate),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .get();
    if (rows.isEmpty) return null;
    final r = rows.first;
    // 与 recentUsageAverage 同口径（审计 #2 修复）：显式底数（含 0）算用量，
    // 无底数且上期<=0 视为无有效历史；读数回退用 billableUsage 从 0 起算。
    final double? base;
    if (r.newMeterBase != null) {
      base = r.newMeterBase;
    } else if (r.previousReading > 0) {
      base = r.previousReading;
    } else {
      base = null;
    }
    if (base == null) return null;
    final usage = billableUsage(r.reading, base);
    return usage > 0 ? usage : null;
  }

  /// 未计费预估（房租整月 + 已启用固定项 + 近 3 期水电均值）
  Future<EstimateResult> estimateCurrent(int contractId) async {
    final contract = await (_db.select(_db.contracts)
          ..where((t) => t.id.equals(contractId)))
        .getSingle();
    final fees = await (_db.select(_db.fixedFees)
          ..where((t) => t.contractId.equals(contractId) & t.active.equals(true)))
        .get();
    final fixed = fees.fold(0, (sum, f) => sum + f.amountCents);
    final rows = await (_db.select(_db.bills)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    final recent = rows
        .map((b) => UtilityPair(waterCents: b.waterCents, elecCents: b.elecCents))
        .toList();
    return estimateUnbilled(
      monthlyRentCents: contract.monthlyRentCents,
      activeFixedCents: fixed,
      recentBills: recent,
    );
  }

  // ============ 状态流转 ============

  /// 标记已交（记录实付金额/支付方式/备注/时间）
  Future<void> markPaid(int billId,
      {String? payMethod, String? note, int? paidAmountCents}) async {
    await (_db.update(_db.bills)..where((t) => t.id.equals(billId))).write(
      BillsCompanion(
        status: const Value(BillDbStatus.paid),
        payMethod: Value(payMethod),
        paidAmountCents:
            paidAmountCents == null ? const Value.absent() : Value(paidAmountCents),
        note: note == null ? const Value.absent() : Value(note),
        paidAt: Value(DateTime.now()),
      ),
    );
  }

  /// 手动调整（减免负数 / 补收正数），重算合计
  Future<void> adjustBill(int billId, int adjustCents, {String? note}) async {
    final bill =
        await (_db.select(_db.bills)..where((t) => t.id.equals(billId)))
            .getSingle();
    final subtotal =
        bill.rentCents + bill.waterCents + bill.elecCents + bill.fixedCents;
    await (_db.update(_db.bills)..where((t) => t.id.equals(billId))).write(
      BillsCompanion(
        adjustCents: Value(adjustCents),
        totalCents: Value(subtotal + adjustCents),
        note: note == null ? const Value.absent() : Value(note),
      ),
    );
  }

  /// 更新账单支付凭证图路径（bills.proof_path）
  Future<void> updateProofPath(int billId, String? path) async {
    await (_db.update(_db.bills)..where((t) => t.id.equals(billId))).write(
      BillsCompanion(proofPath: Value(path)),
    );
  }

  /// 账单分摊明细行（join roommates 拿室友名，按金额降序）
  Future<List<SplitLineView>> billSplitLines(int billId) async {
    final query = _db.select(_db.billSplits).join([
      innerJoin(_db.roommates,
          _db.roommates.id.equalsExp(_db.billSplits.roommateId)),
    ])
      ..where(_db.billSplits.billId.equals(billId))
      ..orderBy([
        OrderingTerm.desc(_db.billSplits.amountCents),
      ]);
    final rows = await query.get();
    return rows
        .map((r) => SplitLineView(
              split: r.readTable(_db.billSplits),
              roommateName: r.readTable(_db.roommates).name,
            ))
        .toList();
  }
}

/// 分摊明细视图行（bill_splits × roommates.name）
class SplitLineView {
  SplitLineView({required this.split, required this.roommateName});

  final BillSplit split;
  final String roommateName;
}
