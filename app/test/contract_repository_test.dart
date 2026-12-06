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
}
