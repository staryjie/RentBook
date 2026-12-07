/// 合同子资源业务层 —— 调价 / 固定费用项 / 室友 / 押金 / 结束合同 / 续租（M5）
///
/// 关键口径（DESIGN.md 业务规则 2/13）：
/// * 调价不回溯：新价格写 price_history（effectiveFrom = 指定账期起点，默认下一账期起点），
///   历史账单不重算；当期已生成账单也不动。
/// * 固定项启用/停用/改额：同走 effectiveFrom 版本化（新行），旧行保留 —— 历史账单口径不变。
/// * 押金：none → held →（partial/returned/disputed），退还金额 ≤ 押金。
/// * 结束合同：status=ended；结束后账期不再生成（ensurePeriods 已按状态跳过）。
/// * 续租：endDate 延长 + 可选新租金（新租金走调价，从续租日起生效）。
library;

import 'package:drift/drift.dart';

import '../domain/contract.dart' as domain;
import '../domain/period_mode.dart';
import '../domain/payment_day.dart' show nextEffectiveDate;
import 'app_database.dart';
import 'billing_repository.dart';

/// 合同子资源仓库
class ContractRepository {
  ContractRepository(this._db, {BillingRepository? billing})
      : _billing = billing;

  final AppDatabase _db;

  /// 交租日/租期调整后收回未来账期重算（由 providers 注入；测试可不注入）
  final BillingRepository? _billing;

  // ============ 新建（全局唯一进行中合同，F-02） ============

  /// 当前进行中合同（全局至多一份）
  Future<domain.Contract?> activeContract() async {
    final contracts = await _db.watchContracts().first;
    for (final c in contracts) {
      if (c.status == domain.ContractStatus.active) return c;
    }
    return null;
  }

  /// 新建合同 + 初始价格史（事务落库）
  ///
  /// 全局只允许一份进行中合同：已有 active 时抛 ArgumentError，
  /// 调用方应先引导用户结束旧合同。价格史与合同同一事务，避免半途落库。
  Future<int> createContract({
    required String title,
    required int monthlyRentCents,
    required DateTime startDate,
    required DateTime endDate,
    String? address,
    int paymentDay = 15,
    PeriodMode periodMode = PeriodMode.anniversary,
    RentMode rentMode = RentMode.shared,
    int depositCents = 0,
    double waterUnitPrice = 5.5,
    double elecUnitPrice = 1.2,
  }) async {
    if (paymentDay < 1 || paymentDay > 31) {
      throw ArgumentError('交租日必须在 1~31（31=月末）之间');
    }
    if (!endDate.isAfter(startDate)) {
      throw ArgumentError('结束日必须晚于开始日');
    }
    final active = await activeContract();
    if (active != null) {
      throw ArgumentError(
          '已有进行中合同「${active.title}」，请先结束当前合同再新建');
    }
    return _db.transaction(() async {
      final id = await _db.createContract(ContractsCompanion.insert(
        title: title,
        address: Value(address),
        monthlyRentCents: monthlyRentCents,
        startDate: startDate,
        endDate: endDate,
        paymentDay: Value(paymentDay),
        periodMode: Value(periodMode),
        rentMode: Value(rentMode),
        depositCents: Value(depositCents),
        status: ContractDbStatus.active,
      ));
      await _db.into(_db.priceHistory).insert(PriceHistoryCompanion.insert(
            contractId: id,
            monthlyRentCents: monthlyRentCents,
            waterUnitPrice: waterUnitPrice,
            elecUnitPrice: elecUnitPrice,
            effectiveFrom: startDate,
          ));
      return id;
    });
  }

  // ============ 价格（调价不回溯） ============

  /// 价格快照视图（合同详情「当前价格」卡）
  ///
  /// 注意：PriceHistory 表的 drift 行类名是 PriceHistoryData（表类同名冲突自动加 Data）。
  Future<PriceHistoryData?> currentPrice(int contractId) async {
    final rows = await (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.desc(t.effectiveFrom)]))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// 调价（房租/水/电任一可变）：写新 price_history 行，自 [effectiveFrom] 账期生效
  ///
  /// 校验：生效日不得早于最近一次调价日（防止历史区间重叠导致匹配歧义）。
  Future<int> changePrice({
    required int contractId,
    required int rentCents,
    required double waterUnitPrice,
    required double elecUnitPrice,
    required DateTime effectiveFrom,
  }) async {
    final latest = await currentPrice(contractId);
    if (latest != null && effectiveFrom.isBefore(latest.effectiveFrom)) {
      throw ArgumentError('生效日早于上次调价日（${latest.effectiveFrom}），历史不回溯');
    }
    // 同步合同表月租金（首页/预估读合同表）
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(ContractsCompanion(monthlyRentCents: Value(rentCents)));
    return _db.into(_db.priceHistory).insert(PriceHistoryCompanion.insert(
          contractId: contractId,
          monthlyRentCents: rentCents,
          waterUnitPrice: waterUnitPrice,
          elecUnitPrice: elecUnitPrice,
          effectiveFrom: effectiveFrom,
        ));
  }

  /// 价格历史（调价记录列表）
  Future<List<PriceHistoryData>> priceHistory(int contractId) {
    return (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.desc(t.effectiveFrom)]))
        .get();
  }

  /// 合同的下一账期起点（调价默认生效日）
  ///
  /// 无账期时按PaymentDay规则退化为「明天 00:00」（见 domain/payment_day.dart）。
  Future<DateTime> nextPeriodStart(int contractId) async {
    final rows = await (_db.select(_db.billingPeriods)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.desc(t.periodStart)]))
        .get();
    return nextEffectiveDate(rows.isEmpty ? null : rows.first.periodEnd);
  }

  // ============ 固定费用项 ============

  /// 已启用固定项（active=true）
  Future<List<FixedFee>> activeFees(int contractId) {
    return (_db.select(_db.fixedFees)
          ..where((t) =>
              t.contractId.equals(contractId) & t.active.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.effectiveFrom)]))
        .get();
  }

  /// 全部固定项（含已停用，供管理列表）
  Future<List<FixedFee>> allFees(int contractId) {
    return (_db.select(_db.fixedFees)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// 新增/启用固定项（如「物业费 ¥120/月」），自 [effectiveFrom] 账期计费
  ///
  /// 同名旧项先停用（版本化：旧口径保留在历史账单里）。
  Future<int> addFee({
    required int contractId,
    required String name,
    required int amountCents,
    required DateTime effectiveFrom,
  }) async {
    await _deactivateFeeNamed(contractId, name);
    return _db.into(_db.fixedFees).insert(FixedFeesCompanion.insert(
          contractId: contractId,
          name: name,
          amountCents: amountCents,
          effectiveFrom: effectiveFrom,
        ));
  }

  /// 停用固定项（下一账期起不再计费；历史账单不回溯）
  Future<void> deactivateFee(int feeId) async {
    await (_db.update(_db.fixedFees)..where((t) => t.id.equals(feeId)))
        .write(const FixedFeesCompanion(active: Value(false)));
  }

  Future<void> _deactivateFeeNamed(int contractId, String name) async {
    await (_db.update(_db.fixedFees)
          ..where((t) =>
              t.contractId.equals(contractId) &
              t.name.equals(name) &
              t.active.equals(true)))
        .write(const FixedFeesCompanion(active: Value(false)));
  }

  // ============ 室友 ============

  /// 室友列表
  Stream<List<Roommate>> watchRoommates(int contractId) {
    return (_db.select(_db.roommates)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  /// 添加室友（用户手动添加，整租无室友）
  Future<int> addRoommate({
    required int contractId,
    required String name,
    String? note,
  }) {
    return _db.into(_db.roommates).insert(RoommatesCompanion.insert(
          contractId: contractId,
          name: name,
          note: Value(note),
        ));
  }

  /// 删除室友（同时清理其分摊规则）
  Future<void> removeRoommate(int roommateId) async {
    await (_db.delete(_db.splitRules)
          ..where((t) => t.roommateId.equals(roommateId)))
        .go();
    await (_db.delete(_db.roommates)..where((t) => t.id.equals(roommateId)))
        .go();
  }

  // ============ 押金 ============

  /// 更新押金状态/退还金额/备注/缴纳日期（退还金额 ≤ 押金，否则抛 ArgumentError）
  Future<void> updateDeposit({
    required int contractId,
    required DepositStatus status,
    int? returnedCents,
    String? note,
    DateTime? paidDate,
  }) async {
    final contract = await (_db.select(_db.contracts)
          ..where((t) => t.id.equals(contractId)))
        .getSingle();
    if (returnedCents != null && returnedCents > contract.depositCents) {
      throw ArgumentError('退还金额不能超过押金（${contract.depositCents} 分）');
    }
    // 状态口径：全额退还时 returned=押金；未收取时清空退还记录
    final resolved = switch (status) {
      DepositStatus.returned => contract.depositCents,
      DepositStatus.none => null,
      _ => returnedCents,
    };
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(ContractsCompanion(
      depositStatus: Value(status),
      depositReturnedCents: Value(resolved),
      depositNote: note == null ? const Value.absent() : Value(note),
      depositPaidDate:
          paidDate == null ? const Value.absent() : Value(paidDate),
    ));
  }

  // ============ 结束合同 / 续租 ============

  /// 结束合同：冻结（ended）；[depositStatus]/[depositReturned]/[depositNote]
  /// 供结束弹窗一并处理押金；历史账单保留只读。
  Future<void> endContract({
    required int contractId,
    DepositStatus? depositStatus,
    int? depositReturnedCents,
    String? depositNote,
  }) async {
    if (depositStatus != null) {
      await updateDeposit(
        contractId: contractId,
        status: depositStatus,
        returnedCents: depositReturnedCents,
        note: depositNote,
      );
    }
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(const ContractsCompanion(status: Value(ContractDbStatus.ended)));
  }

  /// 续租：延长结束日；新租金非空时同步调价（自续租日生效）
  Future<void> renewContract({
    required int contractId,
    required DateTime newEndDate,
    int? newRentCents,
    double? waterUnitPrice,
    double? elecUnitPrice,
  }) async {
    final contract = await (_db.select(_db.contracts)
          ..where((t) => t.id.equals(contractId)))
        .getSingle();
    if (!newEndDate.isAfter(contract.endDate)) {
      throw ArgumentError('新结束日必须晚于当前结束日');
    }
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(ContractsCompanion(endDate: Value(newEndDate)));
    if (newRentCents != null && newRentCents != contract.monthlyRentCents) {
      await changePrice(
        contractId: contractId,
        rentCents: newRentCents,
        waterUnitPrice: waterUnitPrice ?? 0,
        elecUnitPrice: elecUnitPrice ?? 0,
        effectiveFrom: contract.endDate.add(const Duration(days: 1)),
      );
    }
  }

  // ============ 交租日版本化（原型 sh-payday） ============

  /// 交租日变更历史（升序，供账期生成按生效日取版本）
  Future<List<PaymentDayHistoryData>> paymentDayHistory(int contractId) {
    return (_db.select(_db.paymentDayHistory)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.asc(t.effectiveFrom)]))
        .get();
  }

  /// 修改交租日：写历史 + 同步合同主记录（[effectiveFrom] 起生效）
  ///
  /// 已生成账单不动；未来未收账期由 BillingRepository.recalcFutureBills 收回重算。
  Future<void> changePaymentDay({
    required int contractId,
    required int paymentDay,
    required DateTime effectiveFrom,
  }) async {
    if (paymentDay < 1 || paymentDay > 31) {
      throw ArgumentError('交租日必须在 1~31（31=月末）之间');
    }
    await _db.into(_db.paymentDayHistory).insert(PaymentDayHistoryCompanion.insert(
          contractId: contractId,
          paymentDay: paymentDay,
          effectiveFrom: effectiveFrom,
        ));
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(ContractsCompanion(paymentDay: Value(paymentDay)));
    await _billing?.recalcFutureBills(contractId);
  }

  // ============ 租期调整（原型 sh-term） ============

  /// 调整租期起止日（可缩短），未来未收账期收回重算
  Future<void> adjustTerm({
    required int contractId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!endDate.isAfter(startDate)) {
      throw ArgumentError('结束日必须晚于开始日');
    }
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(ContractsCompanion(
      startDate: Value(startDate),
      endDate: Value(endDate),
    ));
    await _billing?.recalcFutureBills(contractId);
  }

  /// 租房方式（合租/整租）：整租不生成分摊
  Future<void> setRentMode(int contractId, RentMode mode) async {
    await (_db.update(_db.contracts)..where((t) => t.id.equals(contractId)))
        .write(ContractsCompanion(rentMode: Value(mode)));
  }

  // ============ 分摊规则（原型 s-roommates） ============

  ///  upsert 单个室友单条费用项规则
  Future<void> upsertSplitRule({
    required int contractId,
    required int roommateId,
    required SplitKind kind,
    required SplitMode mode,
    double? ratio,
    int? fixedCents,
  }) async {
    if (mode == SplitMode.ratio && (ratio == null || ratio < 0 || ratio > 1)) {
      throw ArgumentError('比例必须在 0~1 之间');
    }
    if (mode == SplitMode.fixed && (fixedCents == null || fixedCents < 0)) {
      throw ArgumentError('固定金额必须 ≥ 0');
    }
    final existing = await (_db.select(_db.splitRules)
          ..where((t) =>
              t.roommateId.equals(roommateId) & t.kind.equalsValue(kind)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.splitRules).insert(SplitRulesCompanion.insert(
            contractId: contractId,
            roommateId: roommateId,
            kind: kind,
            mode: mode,
            ratio: Value(mode == SplitMode.ratio ? ratio : null),
            fixedCents: Value(mode == SplitMode.fixed ? fixedCents : null),
          ));
      return;
    }
    await (_db.update(_db.splitRules)..where((t) => t.id.equals(existing.id)))
        .write(SplitRulesCompanion(
      mode: Value(mode),
      ratio: Value(mode == SplitMode.ratio ? ratio : null),
      fixedCents: Value(mode == SplitMode.fixed ? fixedCents : null),
    ));
  }

  /// 合同下全部分摊规则
  Future<List<SplitRule>> splitRules(int contractId) {
    return (_db.select(_db.splitRules)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// 删除室友规则（removeRoommate 已级联调用）
  Future<void> deleteSplitRulesFor(int roommateId) async {
    await (_db.delete(_db.splitRules)
          ..where((t) => t.roommateId.equals(roommateId)))
        .go();
  }

  // ============ 合同附件（原型 s-contract 附件入口） ============

  Future<int> addAttachment({
    required int contractId,
    required String filePath,
    required String mimeType,
  }) {
    return _db.into(_db.attachments).insert(AttachmentsCompanion.insert(
          contractId: contractId,
          filePath: filePath,
          mimeType: mimeType,
        ));
  }

  Future<List<Attachment>> attachments(int contractId) {
    return (_db.select(_db.attachments)
          ..where((t) => t.contractId.equals(contractId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<void> removeAttachment(int id) async {
    await (_db.delete(_db.attachments)..where((t) => t.id.equals(id))).go();
  }
}
