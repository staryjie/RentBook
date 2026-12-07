/// ContractRepository 单元测试 —— 调价不回溯 / 固定项 / 室友 / 押金 / 结束 / 续租（M5）
library;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/contract_repository.dart';
import 'package:rentbook/domain/contract.dart' show ContractStatus;

void main() {
  late AppDatabase db;
  late ContractRepository repo;
  late int contractId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ContractRepository(db);
    contractId = await db.createContract(ContractsCompanion.insert(
      title: '测试公寓 801',
      monthlyRentCents: 260000,
      startDate: DateTime(2026, 1, 15),
      endDate: DateTime(2026, 12, 15),
      status: ContractDbStatus.active,
    ));
    await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
          contractId: contractId,
          monthlyRentCents: 260000,
          waterUnitPrice: 5.5,
          elecUnitPrice: 1.2,
          effectiveFrom: DateTime(2026, 1, 15),
        ));
  });

  tearDown(() => db.close());

  group('调价', () {
    test('changePrice 写新价格史并同步合同表月租金', () async {
      await repo.changePrice(
        contractId: contractId,
        rentCents: 280000,
        waterUnitPrice: 6.0,
        elecUnitPrice: 1.3,
        effectiveFrom: DateTime(2026, 7, 15),
      );
      final c = await db.getContract(contractId);
      expect(c!.monthlyRentCents, 280000);
      final history = await repo.priceHistory(contractId);
      expect(history.length, 2);
      // 旧价格行保留（历史账单口径不变）
      expect(history.any((h) => h.monthlyRentCents == 260000), isTrue);
      expect(history.any((h) => h.monthlyRentCents == 280000), isTrue);
    });

    test('生效日早于上次调价日 → 抛 ArgumentError（不回溯）', () async {
      await repo.changePrice(
        contractId: contractId,
        rentCents: 280000,
        waterUnitPrice: 6.0,
        elecUnitPrice: 1.3,
        effectiveFrom: DateTime(2026, 7, 15),
      );
      expect(
        () => repo.changePrice(
          contractId: contractId,
          rentCents: 200000,
          waterUnitPrice: 5.0,
          elecUnitPrice: 1.0,
          effectiveFrom: DateTime(2026, 3, 15),
        ),
        throwsArgumentError,
      );
    });
  });

  group('固定费用项', () {
    test('addFee 同名旧项停用（版本化），activeFees 只出启用项', () async {
      final first = await repo.addFee(
        contractId: contractId,
        name: '物业费',
        amountCents: 12000,
        effectiveFrom: DateTime(2026, 1, 15),
      );
      // 同名改额再启用 → 旧行停用
      await repo.addFee(
        contractId: contractId,
        name: '物业费',
        amountCents: 15000,
        effectiveFrom: DateTime(2026, 7, 15),
      );
      final all = await repo.allFees(contractId);
      expect(all.length, 2);
      final active = await repo.activeFees(contractId);
      expect(active.length, 1);
      expect(active.first.amountCents, 15000);
      // 旧行 active=false 仍在库（历史口径）
      final oldRow = all.firstWhere((f) => f.id == first);
      expect(oldRow.active, isFalse);
    });

    test('deactivateFee 停用后 activeFees 不再返回', () async {
      final id = await repo.addFee(
        contractId: contractId,
        name: '清洁费',
        amountCents: 3000,
        effectiveFrom: DateTime(2026, 1, 15),
      );
      await repo.deactivateFee(id);
      expect(await repo.activeFees(contractId), isEmpty);
    });
  });

  group('室友', () {
    test('addRoommate + removeRoommate（分摊规则一并删除）', () async {
      final r1 = await repo.addRoommate(contractId: contractId, name: '小林');
      final r2 = await repo.addRoommate(contractId: contractId, name: '阿禾');
      await db.into(db.splitRules).insert(SplitRulesCompanion.insert(
            contractId: contractId,
            roommateId: r1,
            kind: SplitKind.water,
            mode: SplitMode.perHead,
          ));
      await repo.removeRoommate(r1);
      final roommates = await (db.select(db.roommates)
            ..where((t) => t.contractId.equals(contractId)))
          .get();
      expect(roommates.map((r) => r.id), [r2]);
      final rules = await db.select(db.splitRules).get();
      expect(rules, isEmpty); // r1 的分摊规则被级联清理
    });
  });

  group('押金', () {
    test('updateDeposit 部分退还记录金额；returned=押金时用全额口径', () async {
      await db.update(db.contracts).write(ContractsCompanion(
            id: Value(contractId),
            depositCents: const Value(520000),
          ));
      await repo.updateDeposit(
        contractId: contractId,
        status: DepositStatus.partial,
        returnedCents: 200000,
        note: '墙面损坏扣 200',
      );
      final c = await db.getContract(contractId);
      expect(c!.depositStatus, DepositStatus.partial);
      expect(c.depositReturnedCents, 200000);
      expect(c.depositNote, '墙面损坏扣 200');

      await repo.updateDeposit(
          contractId: contractId, status: DepositStatus.returned);
      final c2 = await db.getContract(contractId);
      expect(c2!.depositReturnedCents, 520000); // 全额退还自动取押金
    });

    test('退还金额超过押金 → 抛 ArgumentError', () async {
      await db.update(db.contracts).write(ContractsCompanion(
            id: Value(contractId),
            depositCents: const Value(520000),
          ));
      expect(
        () => repo.updateDeposit(
          contractId: contractId,
          status: DepositStatus.partial,
          returnedCents: 600000,
        ),
        throwsArgumentError,
      );
    });
  });

  group('结束合同 / 续租', () {
    test('endContract 冻结并结算押金', () async {
      await db.update(db.contracts).write(ContractsCompanion(
            id: Value(contractId),
            depositCents: const Value(520000),
          ));
      await repo.endContract(
        contractId: contractId,
        depositStatus: DepositStatus.partial,
        depositReturnedCents: 400000,
        depositNote: '清洁扣款',
      );
      final c = await db.getContract(contractId);
      expect(c!.status, ContractStatus.ended);
      expect(c.depositStatus, DepositStatus.partial);
      expect(c.depositReturnedCents, 400000);
    });

    test('renewContract 延长租期；新租金走调价自旧结束日次日起生效', () async {
      await repo.renewContract(
        contractId: contractId,
        newEndDate: DateTime(2027, 12, 15),
        newRentCents: 270000,
        waterUnitPrice: 5.5,
        elecUnitPrice: 1.2,
      );
      final c = await db.getContract(contractId);
      expect(c!.endDate, DateTime(2027, 12, 15));
      expect(c.monthlyRentCents, 270000);
      final history = await repo.priceHistory(contractId);
      final renewed = history
          .firstWhere((h) => h.monthlyRentCents == 270000);
      expect(renewed.effectiveFrom, DateTime(2026, 12, 16)); // 旧结束日+1
    });

    test('新结束日早于当前结束日 → 抛 ArgumentError', () {
      expect(
        () => repo.renewContract(
          contractId: contractId,
          newEndDate: DateTime(2026, 6, 1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('原型对齐：交租日/租期/租房方式/分摊规则/附件', () {
    test('nextPeriodStart 有账期时取期末次日 00:00（剥离 23:59:59）', () async {
      await db.into(db.billingPeriods).insert(BillingPeriodsCompanion.insert(
            contractId: contractId,
            periodStart: DateTime(2026, 3, 1),
            periodEnd: DateTime(2026, 3, 31, 23, 59, 59),
            dueDate: DateTime(2026, 3, 15),
          ));
      expect(await repo.nextPeriodStart(contractId), DateTime(2026, 4, 1));
    });

    test('changePaymentDay 无账期时 nextPeriodStart 退化为明天 00:00', () async {
      final next = await repo.nextPeriodStart(contractId);
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      expect(next, DateTime(tomorrow.year, tomorrow.month, tomorrow.day));
    });

    test('changePaymentDay 写历史并同步合同，校验范围', () async {
      await repo.changePaymentDay(
        contractId: contractId,
        paymentDay: 20,
        effectiveFrom: DateTime(2026, 7, 15),
      );
      final c = await db.getContract(contractId);
      expect(c!.paymentDay, 20);
      final history = await repo.paymentDayHistory(contractId);
      expect(history, hasLength(1));
      expect(history.first.paymentDay, 20);
      expect(history.first.effectiveFrom, DateTime(2026, 7, 15));
      expect(
        () => repo.changePaymentDay(
          contractId: contractId,
          paymentDay: 32,
          effectiveFrom: DateTime(2026, 8, 1),
        ),
        throwsArgumentError,
      );
    });

    test('adjustTerm 调整起止日并校验', () async {
      await repo.adjustTerm(
        contractId: contractId,
        startDate: DateTime(2026, 2, 1),
        endDate: DateTime(2027, 2, 1),
      );
      final c = await db.getContract(contractId);
      expect(c!.startDate, DateTime(2026, 2, 1));
      expect(c.endDate, DateTime(2027, 2, 1));
      expect(
        () => repo.adjustTerm(
          contractId: contractId,
          startDate: DateTime(2026, 5, 1),
          endDate: DateTime(2026, 4, 1),
        ),
        throwsArgumentError,
      );
    });

    test('setRentMode 切换整租/合租', () async {
      await repo.setRentMode(contractId, RentMode.whole);
      expect((await db.getContract(contractId))!.rentMode, RentMode.whole);
      await repo.setRentMode(contractId, RentMode.shared);
      expect((await db.getContract(contractId))!.rentMode, RentMode.shared);
    });

    test('upsertSplitRule 新建/更新/校验', () async {
      final roommateId = await db.into(db.roommates).insert(
            RoommatesCompanion.insert(contractId: contractId, name: '室友甲'),
          );
      await repo.upsertSplitRule(
        contractId: contractId,
        roommateId: roommateId,
        kind: SplitKind.water,
        mode: SplitMode.ratio,
        ratio: 0.3,
      );
      var rules = await repo.splitRules(contractId);
      expect(rules, hasLength(1));
      expect(rules.first.ratio, closeTo(0.3, 0.00001));

      await repo.upsertSplitRule(
        contractId: contractId,
        roommateId: roommateId,
        kind: SplitKind.water,
        mode: SplitMode.fixed,
        fixedCents: 12000,
      );
      rules = await repo.splitRules(contractId);
      expect(rules, hasLength(1), reason: '同室友同项覆盖不重复');
      expect(rules.first.mode, SplitMode.fixed);
      expect(rules.first.fixedCents, 12000);

      expect(
        () => repo.upsertSplitRule(
          contractId: contractId,
          roommateId: roommateId,
          kind: SplitKind.electricity,
          mode: SplitMode.ratio,
          ratio: 1.5,
        ),
        throwsArgumentError,
      );
    });

    test('附件 CRUD', () async {
      await repo.addAttachment(
        contractId: contractId,
        filePath: '/docs/contract.pdf',
        mimeType: 'application/pdf',
      );
      var list = await repo.attachments(contractId);
      expect(list, hasLength(1));
      expect(list.first.mimeType, 'application/pdf');
      await repo.removeAttachment(list.first.id);
      list = await repo.attachments(contractId);
      expect(list, isEmpty);
    });

    test('updateDeposit 记录缴纳日期', () async {
      await repo.updateDeposit(
        contractId: contractId,
        status: DepositStatus.held,
        paidDate: DateTime(2026, 1, 10),
      );
      expect((await db.getContract(contractId))!.depositPaidDate,
          DateTime(2026, 1, 10));
    });
  });

  group('进行中合同全局唯一（F-02）', () {
    test('已有进行中合同 → createContract 抛 ArgumentError，且不写价格史', () async {
      // setUp 已建一份 active；再建第二份必须被拒。
      expect(
        () => repo.createContract(
          title: '第二份进行中合同',
          monthlyRentCents: 300000,
          startDate: DateTime(2026, 2, 1),
          endDate: DateTime(2026, 12, 31),
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message.toString(),
          'message',
          contains('进行中'),
        )),
      );
      final contracts = await db.watchContracts().first;
      expect(contracts.where((c) => c.status == ContractStatus.active),
          hasLength(1));
      final history = await repo.priceHistory(contractId);
      expect(history, hasLength(1), reason: '被拒的创建不得留下价格史');
    });

    test('结束旧合同后可新建，且初始价格史随合同一起落库', () async {
      await db.endContract(contractId);
      final id = await repo.createContract(
        title: '新合同',
        monthlyRentCents: 300000,
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
        paymentDay: 20,
        waterUnitPrice: 6.0,
        elecUnitPrice: 1.3,
      );
      expect((await db.getContract(id))!.title, '新合同');
      final price = await repo.currentPrice(id);
      expect(price!.monthlyRentCents, 300000);
      expect(price.waterUnitPrice, 6.0);
      expect(price.elecUnitPrice, 1.3);
      expect(await repo.activeContract(), isNotNull);
    });
  });
}
