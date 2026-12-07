import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/billing_repository.dart';
import 'package:rentbook/domain/period_mode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late BillingRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = BillingRepository(db);
  });

  tearDown(() async => db.close());

  /// 建一个标准合同：2026-11-14 ~ 2027-11-14，交租日 15，月租 2600，水 5.5 电 1.2
  Future<int> seedContract({
    DateTime? start,
    int paymentDay = 15,
    int rentCents = 260000,
    PeriodMode periodMode = PeriodMode.anniversary,
  }) async {
    final s = start ?? DateTime(2026, 11, 14);
    final id = await db.createContract(ContractsCompanion.insert(
      title: '测试合同',
      monthlyRentCents: rentCents,
      startDate: s,
      endDate: DateTime(s.year + 1, s.month, s.day),
      paymentDay: Value(paymentDay),
      periodMode: Value(periodMode),
      depositCents: const Value(200000),
      status: ContractDbStatus.active,
    ));
    await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
          contractId: id,
          monthlyRentCents: rentCents,
          waterUnitPrice: 5.5,
          elecUnitPrice: 1.2,
          effectiveFrom: s,
        ));
    return id;
  }

  test('ensurePeriods 幂等生成账期', () async {
    final id = await seedContract();
    final first = await repo.ensurePeriods(id, lookAheadDays: 40);
    expect(first, greaterThanOrEqualTo(2)); // 11-15 / 12-15 至少两期
    final again = await repo.ensurePeriods(id, lookAheadDays: 40);
    expect(again, 0, reason: '重复调用不新增');
  });

  test('generateBill：无抄表 → 纯房租账单', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    expect(period, isNotNull);

    final billId = await repo.generateBill(period!.id);
    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    expect(bill.rentCents, 260000); // 整月不折算
    expect(bill.waterCents, 0);
    expect(bill.elecCents, 0);
    expect(bill.totalCents, 260000);
    expect(bill.status, BillDbStatus.pending);
  });

  test('generateBill：自然月口径首期按天折算（11-14~11-30 = 17 天）', () async {
    final id = await seedContract(
      start: DateTime(2026, 11, 14),
      periodMode: PeriodMode.calendar,
    );
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final all = await (db.select(db.billingPeriods)
          ..where((t) => t.contractId.equals(id))
          ..orderBy([(t) => OrderingTerm.asc(t.periodStart)]))
        .get();
    final first = all.first; // 11-14 ~ 11-30
    expect(first.periodStart.day, 14);
    expect(first.dueDate.day, 15);

    await repo.generateBill(first.id);
    final bill = await (db.select(db.bills)
          ..where((t) => t.periodId.equals(first.id)))
        .getSingle();
    expect(bill.rentCents, 147333); // 2600 × 17 ÷ 30
  });

  test('抄表后重算：水电费进入账单', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    // 抄电表：4398.8 → 4521.3 = 122.5 kWh × 1.2 = 147 元
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.electricity,
      reading: 4521.3,
      previousReading: 4398.8,
    );
    // 抄水表：1075.6 → 1086.4 = 10.8 m³ × 5.5 = 59.4 元
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
    );

    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    expect(bill.elecCents, 14700); // 122.5 × 1.2 = 147 元
    expect(bill.waterCents, 5940); // 10.8 × 5.5 = 59.4 元
    expect(bill.totalCents, 260000 + 14700 + 5940);
  });

  test('换表抄表（水）：newMeterBase 作基线，不用 previousReading', () async {
    // 回归：generateBill 原用 reading - previousReading，换表后会算成
    // 12.6 - 1075.6 的负用量，水费完全错误；应与统计口径一致取 newMeterBase。
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 12.6,
      previousReading: 1075.6,
      newMeterBase: 0,
    );

    final rows = await (db.select(db.meterEvents)
          ..where((t) =>
              t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
        .get();
    expect(rows.single.newMeterBase, 0);
    expect(rows.single.previousReading, 1075.6);

    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    // 12.6 − 0 = 12.6 m³ × 5.5 = 69.3 元；若误用 1075.6 会得到负金额
    expect(bill.waterCents, 6930);
    expect(bill.totalCents, 260000 + 6930);
  });

  test('换表抄表（电）：同样按 newMeterBase 作基线', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.electricity,
      reading: 180,
      previousReading: 5000,
      newMeterBase: 100,
    );

    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    // (180 − 100) × 1.2 = 96 元；若误用 5000 基线会得到负金额
    expect(bill.elecCents, 9600);
    expect(bill.waterCents, 0);
    expect(bill.totalCents, 260000 + 9600);
  });

  test('读数回退允许录入（F39）：28→8 按 8 m³ 计费，不抛错不强制换表', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 8,
      previousReading: 28, // 上期 28 m³，本期 8 m³：回退
    );

    final rows = await (db.select(db.meterEvents)
          ..where((t) =>
              t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
        .get();
    expect(rows.single.reading, 8, reason: '按用户录入的原值记录，不被改写');
    expect(rows.single.previousReading, 28);
    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    expect(bill.waterCents, 4400); // 8 × ¥5.5，从 0 起算而非负数
  });

  test('换表后正常录数（替换路径）：不改 newMeterBase、按底数校验读数', () async {
    // 回归：换表登记写 reading=旧表止数、newMeterBase=新表底数；
    // 之后录新表读数（<旧表止数但>底数）走账期替换路径，
    // ①校验基线必须是 newMeterBase（否则误判回退抛错）；
    // ②replace 不得把 newMeterBase 清成 null（否则计费又退回 previousReading 得负用量）。
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1075.6, // 旧表止数
      previousReading: 1070.0,
      newMeterBase: 0,
    );
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 12.6, // 新表读数（远小于旧表止数，但不小于底数 0）
      previousReading: 0, // 页面传来的基线=newMeterBase
    );

    final rows = await (db.select(db.meterEvents)
          ..where((t) =>
              t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
        .get();
    expect(rows.length, 1, reason: '账期内替换，不追加新行');
    expect(rows.single.reading, 12.6);
    expect(rows.single.newMeterBase, 0, reason: '换表底数不得被普通录数清掉');
    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    expect(bill.waterCents, 6930); // (12.6 − 0) × 5.5
  });

  test('首次录读数（无已生成账单）→ 自动生成当期账单', () async {
    // 回归：此前 recalcCurrentBill 在无账单时 no-op，录读数后永远不出账单
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    // 不先 generateBill，直接抄表（真机冒烟路径）
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
    );
    final period = await repo.currentPeriod(id);
    final bill = await (db.select(db.bills)
          ..where((t) => t.periodId.equals(period!.id)))
        .getSingleOrNull();
    expect(bill, isNotNull, reason: '录读数后应自动生成当期账单');
    expect(bill!.waterCents, 5940); // 10.8 × 5.5
    expect(bill.rentCents, 260000);
  });

  test('同日两条抄表 → latestMeter 取最新一条，不抛 Too many elements', () async {
    // 回归：latestMeter 原用 getSingleOrNull，同日多条抄表抛 StateError
    // （真机冒烟：今日补录两条水表 → 录读数页直接报「Bad state: Too many elements」）
    // 注：修正语义上线后 recordMeterEvent 同账期会替换而非追加，
    // 这里直接插两行以保留 latestMeter 多行健壮性回归。
    final id = await seedContract();
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
    );
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: id,
          kind: MeterKind.water,
          reading: 1097.0,
          previousReading: 1086.4,
          readingDate: DateTime.now(),
        ));
    final latest = await repo.latestMeter(id, MeterKind.water);
    expect(latest, isNotNull);
    expect(latest!.reading, 1097.0); // 取 readingDate 倒序第一条
    // 录读数页保存链路（内部调 latestMeter）不再抛错
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1100.0,
      previousReading: 1097.0,
    );
  });

  test('同账期修正读数 → 替换而非追加（基线不变，旧值不参与计费）', () async {
    // 回归（用户报告）：修正读数时新旧读数一起算——此前修正会追加新行，
    // 计费口径取「最近一条的 previousReading + 本期 reading」，误录的旧值
    // （如电表 45）仍作为基线参与计费。修复后：同账期同表型再次录入 = UPDATE。
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    // 首录：1075.6 → 1086.4 = 10.8 m³ × 5.5 = 59.4 元
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
    );

    // 修正：改为 1090.0（previousReading 参数在替换路径被忽略，基线不变）
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1090.0,
      previousReading: 1086.4,
    );

    // 只有一行：替换而非追加
    final rows = await (db.select(db.meterEvents)
          ..where((t) =>
              t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
        .get();
    expect(rows.length, 1, reason: '同账期修正应替换原行而不是追加');
    expect(rows.single.reading, 1090.0);
    expect(rows.single.previousReading, 1075.6, reason: '基线保持首录时的上期末读数');

    // 账单重算：1090 − 1075.6 = 14.4 m³ × 5.5 = 79.2 元（旧值 1086.4 不参与）
    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    expect(bill.waterCents, 7920);

    // 录读数页「修正模式」判定：当期已录入 → 返回该行
    final inPeriod = await repo.meterInCurrentPeriod(id, MeterKind.water);
    expect(inPeriod, isNotNull);
    expect(inPeriod!.reading, 1090.0);
  });

  test('修正读数低于基线允许记录（F39）：1086.4→1000 按 1000 计费', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
    );
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1000, // < 基线 1075.6：F39 不再拒绝，按 1000 从 0 起算
      previousReading: 1086.4,
    );
    final inPeriod = await repo.meterInCurrentPeriod(id, MeterKind.water);
    expect(inPeriod!.reading, 1000);

    final period = await repo.currentPeriod(id);
    final bill = await (db.select(db.bills)
          ..where((t) => t.periodId.equals(period!.id)))
        .getSingle();
    expect(bill.waterCents, 550000); // 1000 × ¥5.5
  });

  test('期次缺失时录读数 → 自动补生成期次并出账（真机回归 bug）', () async {
    // 回归（真机 2026-12-06）：期次生成此前只挂在启动 bootstrap 与「我的」页
    // 手动入口——新建合同后立刻录读数，billing_periods 为空，
    // currentPeriod=null → recalcCurrentBill 静默返回，账单永远不出。
    final id = await seedContract();
    // 关键：不调用 ensurePeriods，模拟「新建合同后直接录读数」
    expect(await repo.currentPeriod(id), isNull);

    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
    );

    // 期次已自动补生成
    final periods = await (db.select(db.billingPeriods)
          ..where((t) => t.contractId.equals(id)))
        .get();
    expect(periods, isNotEmpty, reason: '录读数应兜底生成账期');

    // 账单已出：10.8 m³ × 5.5 = 59.4 元 + 房租
    final bills = await (db.select(db.bills)
          ..where((t) => t.contractId.equals(id)))
        .get();
    expect(bills, hasLength(1));
    expect(bills.single.waterCents, 5940);
    expect(bills.single.status, BillDbStatus.pending);
  });

  test('跨天修正（昨天录错今天改）→ 同账期内替换', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final yesterday = period!.periodStart.add(const Duration(days: 1));
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1086.4,
      previousReading: 1075.6,
      readingDate: yesterday,
    );
    // 今天修正（readingDate 缺省 = 今天），两天都在同一账期内
    await repo.recordMeterEvent(
      contractId: id,
      kind: MeterKind.water,
      reading: 1088.0,
      previousReading: 1086.4,
    );
    final rows = await (db.select(db.meterEvents)
          ..where((t) =>
              t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
        .get();
    expect(rows.length, 1, reason: '跨天但同账期，仍应替换而不是追加');
    expect(rows.single.reading, 1088.0);
    expect(rows.single.previousReading, 1075.6);
  });

  test('固定项计入账单（active 且已生效）', () async {
    final id = await seedContract();
    await db.into(db.fixedFees).insert(FixedFeesCompanion.insert(
          contractId: id,
          name: '清洁费',
          amountCents: 3000,
          effectiveFrom: DateTime(2026, 11, 14),
        ));
    await db.into(db.fixedFees).insert(FixedFeesCompanion.insert(
          contractId: id,
          name: '物业费',
          amountCents: 12000,
          effectiveFrom: DateTime(2027, 1, 1), // 未生效不计入
        ));
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    await repo.generateBill(period!.id);
    final bill = await (db.select(db.bills)
          ..where((t) => t.periodId.equals(period.id)))
        .getSingle();
    expect(bill.fixedCents, 3000);
    expect(bill.totalCents, 263000);
  });

  test('状态流转：pending → paid', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    final view1 = await repo.getBillView(billId);
    expect(view1!.displayStatus, BillDbStatus.pending);

    await repo.markPaid(billId, payMethod: '微信支付');
    final view2 = await repo.getBillView(billId);
    expect(view2!.displayStatus, BillDbStatus.paid);
    expect(view2.bill.payMethod, '微信支付');
    expect(view2.bill.paidAt, isNotNull);
  });

  test('手动调整：减免进合计', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);

    await repo.adjustBill(billId, -12350, note: '漏损协商减免');
    final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
        .getSingle();
    expect(bill.adjustCents, -12350);
    expect(bill.totalCents, 260000 - 12350);
    expect(bill.note, '漏损协商减免');
  });

  test('watchBills 状态过滤（paid）', () async {
    final id = await seedContract();
    await repo.ensurePeriods(id, lookAheadDays: 0);
    final period = await repo.currentPeriod(id);
    final billId = await repo.generateBill(period!.id);
    await repo.markPaid(billId);

    final paid = await repo.watchBills(statuses: [BillDbStatus.paid]).first;
    expect(paid, hasLength(1));
    expect(paid.first.contractTitle, '测试合同');

    final pending = await repo.watchBills(statuses: [BillDbStatus.pending]).first;
    expect(pending, isEmpty);
  });

  test('未计费预估：无历史水电 → water/elec 为 null', () async {
    final id = await seedContract();
    final est = await repo.estimateCurrent(id);
    expect(est.rentCents, 260000);
    expect(est.waterCents, isNull);
    expect(est.elecCents, isNull);
    expect(est.totalCents, 260000);
  });

  test('estimateCurrent 带固定项', () async {
    final id = await seedContract();
    await db.into(db.fixedFees).insert(FixedFeesCompanion.insert(
          contractId: id,
          name: '清洁费',
          amountCents: 3000,
          effectiveFrom: DateTime(2026, 11, 14),
        ));
    final est = await repo.estimateCurrent(id);
    expect(est.fixedCents, 3000);
    expect(est.totalCents, 263000);
  });

  group('原型对齐：分摊快照 / 未来账期收回', () {
    Future<int> addRoommate(int contractId, String name) =>
        db.into(db.roommates).insert(
              RoommatesCompanion.insert(contractId: contractId, name: name),
            );

    test('整租不生成分摊快照', () async {
      final id = await seedContract();
      await (db.update(db.contracts)..where((t) => t.id.equals(id)))
          .write(const ContractsCompanion(rentMode: Value(RentMode.whole)));
      final r1 = await addRoommate(id, '甲');
      await db.into(db.splitRules).insert(SplitRulesCompanion.insert(
            contractId: id,
            roommateId: r1,
            kind: SplitKind.water,
            mode: SplitMode.perHead,
          ));
      await repo.ensurePeriods(id, lookAheadDays: 0);
      final period = (await repo.currentPeriod(id))!;
      await repo.generateBill(period.id);
      final bill = (await repo.getBillViewByPeriod(period.id))!.bill;
      final splits = await (db.select(db.billSplits)
            ..where((t) => t.billId.equals(bill.id)))
          .get();
      expect(splits, isEmpty);
    });

    test('合租按规则生成分摊快照，水电分别计算', () async {
      final id = await seedContract();
      final r1 = await addRoommate(id, '甲');
      final r2 = await addRoommate(id, '乙');
      await db.into(db.splitRules).insert(SplitRulesCompanion.insert(
            contractId: id,
            roommateId: r1,
            kind: SplitKind.water,
            mode: SplitMode.perHead,
          ));
      await db.into(db.splitRules).insert(SplitRulesCompanion.insert(
            contractId: id,
            roommateId: r2,
            kind: SplitKind.water,
            mode: SplitMode.perHead,
          ));
      await repo.ensurePeriods(id, lookAheadDays: 0);
      final period = (await repo.currentPeriod(id))!;
      await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
            contractId: id,
            kind: MeterKind.water,
            reading: 10,
            previousReading: 0,
            readingDate: period.periodStart,
          ));
      final billId = await repo.generateBill(period.id);
      final splits = await (db.select(db.billSplits)
            ..where((t) => t.billId.equals(billId)))
          .get();
      final water = splits.where((s) => s.kind == SplitKind.water).toList();
      expect(water, hasLength(2));
      final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
          .getSingle();
      expect(water.map((s) => s.amountCents).fold(0, (a, b) => a + b),
          bill.waterCents);
    });

    test('recalcFutureBills 收回未来未付账期，保留已付历史', () async {
      final id = await seedContract(start: DateTime.now().subtract(const Duration(days: 40)));
      await repo.ensurePeriods(id, lookAheadDays: 120);
      final all = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id))
            ..orderBy([(t) => OrderingTerm.asc(t.periodStart)]))
          .get();
      final past = all.first;
      final future = all.last;
      await repo.generateBill(past.id);
      final pastBill = await (db.select(db.bills)
            ..where((t) => t.periodId.equals(past.id)))
          .getSingle();
      await repo.markPaid(pastBill.id, payMethod: '微信');
      await repo.generateBill(future.id);

      final removed = await repo.recalcFutureBills(id);
      expect(removed, greaterThanOrEqualTo(1));
      final after = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get();
      expect(after.any((p) => p.id == past.id), isTrue, reason: '已交账期保留');
      expect(after.any((p) => p.id == future.id), isFalse, reason: '未来账期收回');
    });
  });

  group('原型对齐：F-15 折算 / F-16 实付 / F-10-F-11 估读', () {
    test('F-15 非整月账期：自然月口径首期固定项按天折算，账期标 isPartial', () async {
      final id = await seedContract(periodMode: PeriodMode.calendar); // 11-14~11-30 = 17 天
      await db.into(db.fixedFees).insert(FixedFeesCompanion.insert(
            contractId: id,
            name: '清洁费',
            amountCents: 3000,
            effectiveFrom: DateTime(2026, 11, 14),
          ));
      // calendar 整月账期交租日在下月 15 号，窗口需覆盖到 2027-01-15
      await repo.ensurePeriods(id, lookAheadDays: 60);
      final periods = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id))
            ..orderBy([(t) => OrderingTerm.asc(t.periodStart)]))
          .get();
      final first = periods.first;
      expect(first.isPartial, isTrue, reason: '自然月口径月中起租首期应标非整月');
      expect(periods.length, greaterThanOrEqualTo(2),
          reason: '首期与整月账期交租日不同，不应被按 dueDate 判重漏掉');

      final firstBillId = await repo.generateBill(first.id);
      final firstBill = await (db.select(db.bills)
            ..where((t) => t.id.equals(firstBillId)))
          .getSingle();
      expect(firstBill.rentCents, 147333); // 2600 × 17 ÷ 30
      expect(firstBill.fixedCents, 1700); // 30 元 × 17 ÷ 30，整额 3000 是错的

      final whole = periods.firstWhere((p) => !p.isPartial);
      final wholeId = await repo.generateBill(whole.id);
      final wholeBill = await (db.select(db.bills)
            ..where((t) => t.id.equals(wholeId)))
          .getSingle();
      expect(wholeBill.fixedCents, 3000, reason: '整月不折算');
    });

    test('F-16 标记已交录入实付金额 → 落库且应付不变', () async {
      final id = await seedContract();
      await repo.ensurePeriods(id, lookAheadDays: 0);
      final period = await repo.currentPeriod(id);
      final billId = await repo.generateBill(period!.id);

      await repo.markPaid(billId,
          payMethod: '微信', paidAmountCents: 250000, note: '房东减免后实付');
      final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
          .getSingle();
      expect(bill.paidAmountCents, 250000);
      expect(bill.totalCents, 260000, reason: '应付金额不被实付覆盖');
      expect(bill.status, BillDbStatus.paid);
    });

    test('F-10/F-11 估读：本期按估读计费，下期基线跳过估读', () async {
      final id = await seedContract();
      await repo.ensurePeriods(id, lookAheadDays: 0);
      final period = await repo.currentPeriod(id);
      final billId = await repo.generateBill(period!.id);

      await repo.recordMeterEvent(
        contractId: id,
        kind: MeterKind.water,
        reading: 1086.4,
        previousReading: 1075.6,
        isEstimate: true,
      );
      final bill = await (db.select(db.bills)..where((t) => t.id.equals(billId)))
          .getSingle();
      expect(bill.waterCents, 5940, reason: '估读参与本期账单计费');

      final latest = await repo.latestMeter(id, MeterKind.water);
      expect(latest, isNull, reason: '估读不推进下期基线');

      // 下期录真实读数：基线仍是估读前的 1075.6，同账期替换估读行
      await repo.recordMeterEvent(
        contractId: id,
        kind: MeterKind.water,
        reading: 1097.2,
        previousReading: 1075.6,
      );
      final rows = await (db.select(db.meterEvents)
            ..where((t) =>
                t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
          .get();
      expect(rows.length, 1, reason: '同账期真实读数替换估读');
      expect(rows.single.isEstimate, isFalse);
    });
  });
}
