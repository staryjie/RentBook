/// ExportService 单元测试 —— CSV 格式/BOM/转义 + JSON 备份恢复往返（M6）
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/billing_repository.dart';
import 'package:rentbook/data/export_service.dart';
import 'package:rentbook/domain/export_builder.dart';

void main() {
  late AppDatabase db;
  late ExportService svc;
  late BillingRepository billing;
  late int contractId;
  late int periodId;
  late Directory tmp;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tmp = await Directory.systemTemp.createTemp('rentbook_test');
    svc = ExportService(db, tempDirResolver: () => tmp.path);
    billing = BillingRepository(db);
    contractId = await db.createContract(ContractsCompanion.insert(
      title: '测试公寓, 801', // 故意含逗号：验证 CSV 转义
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
    await billing.ensurePeriods(contractId);
    final period = (await (db.select(db.billingPeriods)
          ..where((t) => t.contractId.equals(contractId)))
        .get()).first;
    periodId = period.id;
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  group('CSV 构造器（纯函数）', () {
    test('csvEscape：逗号/引号/换行正确转义', () {
      expect(csvEscape('plain'), 'plain');
      expect(csvEscape('a,b'), '"a,b"');
      expect(csvEscape('say "hi"'), '"say ""hi"""');
      expect(csvEscape('line1\nline2'), '"line1\nline2"');
      expect(csvEscape(null), '');
    });

    test('buildBillsCsv：表头+一行，金额分转元', () {
      final csv = buildBillsCsv([
        (
          id: 1,
          contractTitle: '测试公寓',
          periodStart: DateTime(2026, 11, 15),
          periodEnd: DateTime(2026, 12, 14),
          dueDate: DateTime(2026, 12, 15),
          rentCents: 260000,
          waterCents: 5940,
          elecCents: 14700,
          fixedCents: 3000,
          adjustCents: -12350,
          totalCents: 271290,
          statusLabel: 'paid',
          payMethod: '微信',
          paidAt: DateTime(2026, 12, 14),
          note: '含调整',
        )
      ]);
      final lines = csv.trim().split('\n');
      expect(lines.length, 2);
      expect(lines[0], startsWith('账单ID,合同'));
      // 260000 分 = ¥2,600.00（formatCents 千分位，含逗号被 CSV 转义包裹）
      expect(lines[1], contains('"2,600.00"'));
      expect(lines[1], contains('-123.50'));
      expect(lines[1], contains('"2,712.90"'));
      expect(lines[1], contains('paid'));
    });
  });

  group('月账单文本', () {
    test('含明细行/合计/分摊，读数两位小数', () {
      final text = buildMonthlyBillText((
        contractTitle: '测试公寓',
        periodStart: DateTime(2026, 11, 15),
        periodEnd: DateTime(2026, 12, 14),
        dueDate: DateTime(2026, 12, 15),
        rentCents: 260000,
        waterCents: 5940,
        elecCents: 14700,
        fixedCents: 3000,
        adjustCents: 0,
        totalCents: 283640,
        statusLabel: 'pending',
        meterLines: [
          (label: '水费', usage: 10.8, unit: 'm³', unitPrice: 5.5, cents: 5940),
          (label: '电费', usage: 122.5, unit: 'kWh', unitPrice: 1.2, cents: 14700),
        ],
        splits: [
          (roommateName: '小林', kindLabel: '水', amountCents: 2970),
          (roommateName: '小林', kindLabel: '电', amountCents: 7350),
        ],
        note: null,
      ));
      expect(text, contains('月账单 · 测试公寓'));
      expect(text, contains('基本房租'));
      expect(text, contains('10.8m³ × 5.50元'));
      expect(text, contains('122.5kWh × 1.20元'));
      expect(text, contains('应付合计'));
      expect(text, contains('小林')); // 分摊按室友聚合
    });
  });

  group('JSON 备份/恢复', () {
    test('exportBackup 12 表全量且 JSON 可解析', () async {
      // 造数据：账单 + 固定项 + 室友 + 设置
      final billId = await billing.generateBill(periodId);
      await billing.markPaid(billId, payMethod: '支付宝');
      await db.into(db.fixedFees).insert(FixedFeesCompanion.insert(
            contractId: contractId,
            name: '物业费',
            amountCents: 12000,
            effectiveFrom: DateTime(2026, 1, 15),
          ));
      await db.into(db.appSettings).insert(AppSettingsCompanion.insert(
            key: 'notify.hour',
            value: '9',
          ));

      final path = await svc.exportBackup();
      final raw = File(path).readAsStringSync();
      // JSON 备份无 BOM（BOM 会破坏 jsonDecode）
      expect(raw.startsWith('\uFEFF'), isFalse);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      expect(map['app'], 'RentBook');
      expect(map['version'], 2);
      final tables = map['tables'] as Map<String, dynamic>;
      expect(tables.length, 12);
      expect((tables['contracts'] as List).length, 1);
      expect((tables['bills'] as List).length, 1);
      expect((tables['app_settings'] as List).length, 1);
    });

    test('restoreBackup：清库重灌后数据一致（往返）', () async {
      final billId = await billing.generateBill(periodId);
      await billing.adjustBill(billId, -12350, note: '减免');
      final path = await svc.exportBackup();
      final json = File(path).readAsStringSync(); // 无 BOM，直接解析

      // 破坏现场：追加一条新合同 + 清掉账单
      await db.createContract(ContractsCompanion.insert(
        title: '干扰数据',
        monthlyRentCents: 999999,
        startDate: DateTime(2026, 2, 1),
        endDate: DateTime(2027, 2, 1),
        status: ContractDbStatus.active,
      ));
      await (db.delete(db.bills)).go();

      await svc.restoreBackup(json);

      final contracts = await db.select(db.contracts).get();
      expect(contracts.length, 1, reason: '恢复应覆盖删除干扰合同');
      expect(contracts.single.title, '测试公寓, 801');
      final bills = await db.select(db.bills).get();
      expect(bills.length, 1);
      expect(bills.single.adjustCents, -12350);
      // 首期账期：paymentDay=15 与 startDate(01-15) 同日 → 折算 1 天租金 8667
      expect(bills.single.rentCents, 8667);
      expect(bills.single.totalCents, 8667 - 12350);
    });

    test('restoreBackup：非 RentBook 文件 / 高版本 → FormatException', () async {
      expect(
        () => svc.restoreBackup(jsonEncode({'app': 'Other'})),
        throwsFormatException,
      );
      expect(
        () => svc.restoreBackup(jsonEncode({'app': 'RentBook', 'version': 99})),
        throwsFormatException,
      );
    });

    test('restoreBackup：DateTime ISO8601 字符串正确还原', () async {
      await billing.generateBill(periodId);
      final path = await svc.exportBackup();
      final json = File(path).readAsStringSync();

      // 清库后恢复，读数日期应保持 DateTime 类型而非字符串
      await (db.delete(db.bills)).go();
      await (db.delete(db.billingPeriods)).go();
      await svc.restoreBackup(json);
      final periods = await db.select(db.billingPeriods).get();
      expect(periods, isNotEmpty);
      expect(periods.first.periodStart, isA<DateTime>());
      expect(periods.first.periodStart.year, 2026);
    });
  });
}
