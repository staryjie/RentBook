/// M7 数据层测试 —— ImportService：CSV 解析 / 表头映射 / 事务写入全链路（内存库）
/// + 2026-12 数据完整性回归：批内同月去重、非法合同 id 拒绝、倒序 CSV 抄表链基线。
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/billing_repository.dart';
import 'package:rentbook/data/import_service.dart';
import 'package:rentbook/domain/billing_engine.dart' show billableUsage;
import 'package:rentbook/domain/import_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ImportService svc;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    svc = ImportService(db);
  });

  tearDown(() async => db.close());

  /// 建标准合同：2026-11-14 起、交租日 15、月租 2600、水 5.5 电 1.2
  Future<int> seedContract({DateTime? start}) async {
    final s = start ?? DateTime(2026, 11, 14);
    final id = await db.createContract(ContractsCompanion.insert(
      title: '测试合同',
      monthlyRentCents: 260000,
      startDate: s,
      endDate: DateTime(s.year + 1, s.month, s.day),
      paymentDay: const Value(15),
      status: ContractDbStatus.active,
    ));
    await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
          contractId: id,
          monthlyRentCents: 260000,
          waterUnitPrice: 5.5,
          elecUnitPrice: 1.2,
          effectiveFrom: s,
        ));
    return id;
  }

  group('parseCsv', () {
    test('基本解析：表头 + 数据行 + BOM 兼容', () {
      const csv =
          '\uFEFF月份,房租,水费,电费,状态\n2026-07,2600,54.4,140.1,已交\n2026-08,2600,,,已交\n';
      final r = svc.parseCsv(csv);
      expect(r.headers, ['月份', '房租', '水费', '电费', '状态']);
      expect(r.rows.length, 2);
      expect(r.rows[0], ['2026-07', '2600', '54.4', '140.1', '已交']);
      expect(r.encoding, 'UTF-8');
    });

    test('引号包裹（含逗号/换行）与 "" 转义', () {
      const csv = '月份,房租,备注\n"2026-07","2,600","含,逗号""引号"""\n';
      final r = svc.parseCsv(csv);
      expect(r.rows.single[1], '2,600');
      expect(r.rows.single[2], '含,逗号"引号"');
    });

    test('CRLF 行结束与末行无换行', () {
      const csv = '月份,房租\r\n2026-07,2600\r\n2026-08,2600';
      final r = svc.parseCsv(csv);
      expect(r.rows.length, 2);
    });

    test('短行补空、空行跳过', () {
      const csv = '月份,房租,水费\n2026-07,2600\n\n2026-08,2600,54.4\n';
      final r = svc.parseCsv(csv);
      expect(r.rows.length, 2);
      expect(r.rows[0], ['2026-07', '2600', '']);
    });

    test('P2：sourceLines 保留物理行号（空行/引号内换行不错位）', () {
      const csv = '月份,房租,备注\n'
          '2026-07,2600,正常\n'
          '\n'
          '"2026-08",2600,"跨\n行备注"\n'
          '2026-09,2600,末行';
      final r = svc.parseCsv(csv);
      expect(r.rows.length, 3);
      // 表头=1，第2行数据=2；第3行空行跳过；第4-5行引号内换行仍算一行=4；末行=6
      expect(r.sourceLines, [2, 4, 6]);
    });
  });

  group('mapHeaders 表头自动映射', () {
    test('标准中文表头全识别', () {
      final m = ImportService.mapHeaders(
          ['账单月份', '基本房租', '水量', '水费', '电量', '电费', '固定费用', '状态', '备注']);
      expect(m['month'], 0);
      expect(m['rent'], 1);
      expect(m['waterUsage'], 2);
      expect(m['waterFee'], 3);
      expect(m['elecUsage'], 4);
      expect(m['elecFee'], 5);
      expect(m['fixed'], 6);
      expect(m['status'], 7);
      expect(m['note'], 8);
    });

    test('变体表头（月/租金/用水量/用电量/说明）', () {
      final m = ImportService.mapHeaders(['月', '租金', '用水量', '用电量', '说明']);
      expect(m['month'], 0);
      expect(m['rent'], 1);
      expect(m['waterUsage'], 2);
      expect(m['elecUsage'], 3);
      expect(m['note'], 4);
    });

    test('缺列不映射（month 缺失时由调用方判错）', () {
      final m = ImportService.mapHeaders(['房租', '水费']);
      expect(m.containsKey('month'), isFalse);
    });
  });

  group('rowFromCsvRow 行解析', () {
    test('金额列优先；状态/备注透传', () {
      final cols = ImportService.mapHeaders(['月份', '房租', '水用量', '水费', '状态', '备注']);
      final row = svc.rowFromCsvRow(
        cols: cols,
        cells: ['2026-07', '2600', '9.9', '54.4', '待交', '少收50'],
        sourceLine: 2,
        waterPrice: 5.5,
        elecPrice: 1.2,
      );
      expect(row, isNotNull);
      expect(row!.month, DateTime(2026, 7));
      expect(row.rentCents, 260000);
      expect(row.waterUsage, 9.9);
      expect(row.waterCents, 5440); // 金额列优先
      expect(row.status, ImportStatus.pending);
      expect(row.note, '少收50');
    });

    test('只有用量按单价折算（水 9.9×5.5=54.45 → 5445 分）', () {
      final cols = ImportService.mapHeaders(['月份', '房租', '水用量']);
      final row = svc.rowFromCsvRow(
        cols: cols,
        cells: ['2026-07', '2600', '9.9'],
        sourceLine: 2,
        waterPrice: 5.5,
        elecPrice: 1.2,
      );
      expect(row!.waterCents, 5445);
      expect(row.elecCents, isNull);
    });

    test('月份非法 → null（由 preview 收集）', () {
      final cols = ImportService.mapHeaders(['月份', '房租']);
      expect(
        svc.rowFromCsvRow(
          cols: cols,
          cells: ['abc', '2600'],
          sourceLine: 2,
          waterPrice: 5.5,
          elecPrice: 1.2,
        ),
        isNull,
      );
    });
  });

  group('writeImport 事务写入', () {
    test('历史月份（账期序列之外）→ 新建历史账期 + 账单', () async {
      final id = await seedContract(); // 2026-11-14 起
      final written = await svc.writeImport(id, [
        ImportRow(
          month: DateTime(2026, 7),
          rentCents: 260000,
          waterCents: 5440,
          elecCents: 14010,
          fixedCents: 3000,
          status: ImportStatus.paid,
          note: '旧账',
        ),
      ]);
      expect(written, 1);

      final periods = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get();
      final hist = periods.firstWhere((p) => p.periodStart.month == 7);
      expect(hist.periodStart, DateTime(2026, 7, 1));
      expect(hist.generated, isTrue);

      final bill = await (db.select(db.bills)
            ..where((t) => t.periodId.equals(hist.id)))
          .getSingle();
      expect(bill.rentCents, 260000);
      expect(bill.waterCents, 5440);
      expect(bill.elecCents, 14010);
      expect(bill.fixedCents, 3000);
      expect(bill.totalCents, 260000 + 5440 + 14010 + 3000);
      expect(bill.status, BillDbStatus.paid);
      expect(bill.note, '旧账');
    });

    test('与既有账期匹配的月份 → 写入该期（期次复用不新建）', () async {
      final id = await seedContract();
      // 先用仓库逻辑推演出未来期次（真实 App 中 createContract 后由 ensurePeriods 生成）
      final repo = BillingRepository(db);
      await repo.ensurePeriods(id, lookAheadDays: 40);
      final periodsBefore = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get();
      expect(periodsBefore, isNotEmpty);
      // 11-14 落在 P1（合同开始日 ~ 首个交租日）→ 复用期次
      final written = await svc.writeImport(id, [
        ImportRow(month: DateTime(2026, 11, 14), rentCents: 260000),
      ]);
      expect(written, 1);
      final periodsAfter = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get();
      expect(periodsAfter.length, periodsBefore.length, reason: '复用既有账期，不新建');

      final bill =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id))).get();
      expect(bill.length, 1);
      expect(bill.single.periodId, periodsBefore.first.id);
    });

    test('F-19b 既有账期分支带读数 → 每条表型只写一条 meter_event（不重复）', () async {
      final id = await seedContract();
      final repo = BillingRepository(db);
      await repo.ensurePeriods(id, lookAheadDays: 40);
      final written = await svc.writeImport(id, [
        ImportRow(
          month: DateTime(2026, 11, 14),
          rentCents: 260000,
          waterMeterReading: 1020.5,
          elecMeterReading: 4400,
        ),
      ]);
      expect(written, 1);
      final events = await (db.select(db.meterEvents)
            ..where((t) => t.contractId.equals(id)))
          .get();
      expect(events.length, 2,
          reason: 'F-19b：writeImport 既有账期分支第257/278行重复调用 _writeMeterEvents');
      expect(events.where((e) => e.kind == MeterKind.water).length, 1);
      expect(events.where((e) => e.kind == MeterKind.electricity).length, 1);
    });

    test('同月已存在账单 → 跳过不重复写入', () async {
      final id = await seedContract();
      final row = ImportRow(month: DateTime(2026, 7), rentCents: 260000);
      expect(await svc.writeImport(id, [row]), 1);
      expect(await svc.writeImport(id, [row]), 0); // 第二次跳过
      final bills =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id))).get();
      expect(bills.length, 1);
    });

    test('existingMonthKeys 返回已有账单月份', () async {
      final id = await seedContract();
      await svc.writeImport(id, [
        ImportRow(month: DateTime(2026, 7), rentCents: 260000),
      ]);
      final keys = await svc.existingMonthKeys(id);
      expect(keys, contains('2026-07'));
    });

    test('数据完整性：跨月账期的起始月也进入 existingMonthKeys（防跨月重复导入）', () async {
      final id = await seedContract();
      // 模拟跨月账期（12-15 ~ 01-14，归属 12 月），与导入的 12 月行应判重。
      final periodId = await db.into(db.billingPeriods).insert(
            BillingPeriodsCompanion.insert(
              contractId: id,
              periodStart: DateTime(2026, 12, 15),
              periodEnd: DateTime(2027, 1, 14, 23, 59, 59),
              dueDate: DateTime(2027, 1, 14),
              generated: const Value(true),
            ),
          );
      await db.into(db.bills).insert(BillsCompanion.insert(
            contractId: id,
            periodId: periodId,
            rentCents: 260000,
            totalCents: 260000,
            status: BillDbStatus.paid,
          ));

      final keys = await svc.existingMonthKeys(id);
      expect(keys, contains('2026-12'),
          reason: '跨月账期 periodStart=12-15 的账单应占住 12 月 key');
      expect(keys, contains('2027-01'), reason: '账期覆盖 1 月也应占住');

      // 预览阶段应把 12 月导入行判为重复（而不是放行后写入返回 0）。
      final preview = previewImport(
        rows: [ImportRow(month: DateTime(2026, 12), rentCents: 260000)],
        existingMonthKeys: keys,
      );
      expect(preview.writable, 0);
      expect(preview.duplicates, 1);
    });

    test('数据完整性：CSV 电表读数回退（100→80）按 billableUsage 计费，不产生负金额', () async {
      final id = await seedContract();
      // 上一期电表读数 100（无换表底数）；本期通过 CSV 导入读数 80。
      await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
            contractId: id,
            kind: MeterKind.electricity,
            reading: 100,
            previousReading: 0,
            readingDate: DateTime(2026, 6, 30),
          ));

      const csv = '月份,房租,电表读数\n2026-07,2600,80\n';
      final parsed = svc.parseCsv(csv);
      final cols = ImportService.mapHeaders(parsed.headers);
      final row = svc.rowFromCsvRow(
        cols: cols,
        cells: parsed.rows.single,
        sourceLine: parsed.sourceLines.single,
        waterPrice: 5.5,
        elecPrice: 1.2,
      );
      expect(row, isNotNull);
      expect(row!.elecMeterReading, 80);
      // rowFromCsvRow 没有读数基线，金额由 writeImport 阶段回填。
      expect(row.elecCents, isNull);

      expect(await svc.writeImport(id, [row]), 1);

      final bill =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id)))
              .getSingle();
      expect(bill.totalCents, greaterThanOrEqualTo(0),
          reason: '读数回退不得产生负金额');
      // billableUsage(80, 100) = 80（视为换表从 0 起算），80 kWh × 1.2 元 = 9600 分。
      expect(bill.elecCents, 9600);
      expect(bill.totalCents, 260000 + 9600);

      final elecEvent = await (db.select(db.meterEvents)
            ..where((t) => t.contractId.equals(id) &
                t.kind.equalsValue(MeterKind.electricity) &
                t.readingDate.equals(DateTime(2026, 7, 31))))
          .getSingle();
      expect(elecEvent.reading, 80);
      expect(elecEvent.previousReading, 100);
      expect(billableUsage(elecEvent.reading, elecEvent.previousReading), 80,
          reason: '账单口径用量应为 80 而非负数');
    });

    test('数据完整性：批内同月去重——两行同月只建一个账期+一张账单', () async {
      final id = await seedContract();
      final written = await svc.writeImport(id, [
        ImportRow(month: DateTime(2026, 7), rentCents: 260000, waterCents: 1000),
        ImportRow(month: DateTime(2026, 7), rentCents: 260000, waterCents: 2000),
      ]);
      expect(written, 1, reason: '同月重复只写第一条');
      final bills =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id))).get();
      expect(bills.length, 1);
      final periods = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get();
      expect(periods.length, 1);
    });

    test('数据完整性：合同 id 非法（0）直接拒绝，不产生孤儿账单', () async {
      await expectLater(
        svc.writeImport(0, [ImportRow(month: DateTime(2026, 7), rentCents: 260000)]),
        throwsA(isA<ArgumentError>()),
      );
      expect(await db.select(db.bills).get(), isEmpty);
    });

    test('数据完整性：倒序 CSV 按月份升序写入，抄表链基线不丢', () async {
      final id = await seedContract();
      // 倒序提供：先 8 月后 7 月，各自带月末读数
      await svc.writeImport(id, [
        ImportRow(month: DateTime(2026, 8), rentCents: 260000,
            waterMeterReading: 40, waterCents: 1100),
        ImportRow(month: DateTime(2026, 7), rentCents: 260000,
            waterMeterReading: 20, waterCents: 1100),
      ]);
      final meters = await (db.select(db.meterEvents)
            ..where((t) => t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water))
            ..orderBy([(t) => OrderingTerm.asc(t.readingDate)]))
          .get();
      expect(meters.length, 2);
      // 7 月先写：基线 0；8 月后写：基线应取 7 月读数 20（不因倒序丢成 0）
      expect(meters[1].previousReading, 20,
          reason: '按月份升序写入后，8 月抄表应继承 7 月读数作基线');
    });

    test('手动补录 writeManual 等价单行 writeImport', () async {
      final id = await seedContract();
      final n = await svc.writeManual(
        id,
        ImportRow(
          month: DateTime(2026, 6),
          rentCents: 260000,
          waterUsage: 9.9,
          waterCents: 5445,
        ),
      );
      expect(n, 1);
      final bills =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id))).get();
      expect(bills.single.waterCents, 5445);
    });

    test('待交状态写库（提醒引擎按状态过滤，导入天然不计入提醒）', () async {
      final id = await seedContract();
      await svc.writeImport(id, [
        ImportRow(
          month: DateTime(2026, 7),
          rentCents: 260000,
          status: ImportStatus.pending,
        ),
      ]);
      final bills =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id))).get();
      expect(bills.single.status, BillDbStatus.pending);
    });

    group('M8 抄表读数写入 meter_events', () {
      test('单月带读数 → 写入水/电两条事件（previousReading=0，抄表日=月末）', () async {
        final id = await seedContract();
        await svc.writeImport(id, [
          ImportRow(
            month: DateTime(2026, 7),
            rentCents: 260000,
            waterMeterReading: 1020.5,
            elecMeterReading: 4400,
          ),
        ]);
        final events = await (db.select(db.meterEvents)
              ..where((t) => t.contractId.equals(id)))
            .get();
        expect(events.length, 2);
        final water = events.firstWhere((e) => e.kind == MeterKind.water);
        expect(water.reading, 1020.5);
        expect(water.previousReading, 0, reason: '无更早历史读数，基线 0');
        expect(water.readingDate, DateTime(2026, 7, 31), reason: '抄表日=导入月月末');
        expect(water.note, '历史导入');
        final elec = events.firstWhere((e) => e.kind == MeterKind.electricity);
        expect(elec.reading, 4400);
        expect(elec.previousReading, 0);
      });

      test('读数链推导：六月读数 1000 → 七月 previousReading=1000', () async {
        final id = await seedContract();
        await svc.writeImport(id, [
          ImportRow(
              month: DateTime(2026, 6),
              rentCents: 260000,
              waterMeterReading: 1000),
          ImportRow(
              month: DateTime(2026, 7),
              rentCents: 260000,
              waterMeterReading: 1010.6),
        ]);
        final events = await (db.select(db.meterEvents)
              ..where((t) => t.contractId.equals(id) &
                  t.kind.equalsValue(MeterKind.water)))
            .get();
        expect(events.length, 2);
        final june = events.firstWhere((e) => e.readingDate.month == 6);
        final july = events.firstWhere((e) => e.readingDate.month == 7);
        expect(june.previousReading, 0);
        expect(july.previousReading, 1000, reason: '读数链：上一条期末读数');
        expect(july.reading, 1010.6);
      });

      test('不填读数 → 不写 meter_events（纯账单行兼容）', () async {
        final id = await seedContract();
        await svc.writeImport(id, [
          ImportRow(month: DateTime(2026, 7), rentCents: 260000),
        ]);
        final events = await (db.select(db.meterEvents)
              ..where((t) => t.contractId.equals(id)))
            .get();
        expect(events, isEmpty);
      });

      test('跳过的重复月不写读数（已有账单的月份原样保留）', () async {
        final id = await seedContract();
        final row = ImportRow(
            month: DateTime(2026, 7),
            rentCents: 260000,
            waterMeterReading: 999);
        expect(await svc.writeImport(id, [row]), 1);
        expect(await svc.writeImport(id, [row]), 0); // 第二次整体跳过
        final events = await (db.select(db.meterEvents)
              ..where((t) => t.contractId.equals(id)))
            .get();
        expect(events.length, 1, reason: '重复写入被跳过，读数不重复');
      });

      test('M9 金额回填：有基线月份按用量×单价回填 bills 水电金额', () async {
        final id = await seedContract();
        await svc.writeImport(id, [
          ImportRow(month: DateTime(2026, 6), rentCents: 260000,
              waterMeterReading: 1000, elecMeterReading: 4000),
          ImportRow(month: DateTime(2026, 7), rentCents: 260000,
              waterMeterReading: 1010, elecMeterReading: 4100),
        ]);
        final bills = await (db.select(db.bills)
              ..where((t) => t.contractId.equals(id)))
            .get();
        expect(bills.length, 2);
        // 六月首期无基线 → 不回填（water/elec = 0）
        final june = bills.firstWhere((b) => b.waterCents == 0 && b.elecCents == 0);
        expect(june.rentCents, 260000);
        // 七月有基线 → 回填 (1010−1000)×5.5=55 元、(4100−4000)×1.2=120 元
        final july = bills.firstWhere((b) => b.id != june.id);
        expect(july.waterCents, 5500, reason: '10 m³ × 5.5 元');
        expect(july.elecCents, 12000, reason: '100 kWh × 1.2 元');
        expect(july.totalCents, 260000 + 5500 + 12000,
            reason: '回填金额计入总额（CSV 无金额列时 total 同步补齐）');
      });

      test('M9 金额回填：CSV 已带金额列时以 CSV 为准（读数只进 meter_events）', () async {
        final id = await seedContract();
        await svc.writeImport(id, [
          ImportRow(month: DateTime(2026, 6), rentCents: 260000,
              waterMeterReading: 1000, elecMeterReading: 4000),
          ImportRow(month: DateTime(2026, 7), rentCents: 260000,
              waterMeterReading: 1010, elecMeterReading: 4100,
              waterCents: 6050, elecCents: 13000), // 用户手填金额与推算不同
        ]);
        final bills = await (db.select(db.bills)
              ..where((t) => t.contractId.equals(id)))
            .get();
        final july = bills.firstWhere((b) => b.waterCents == 6050);
        expect(july.elecCents, 13000, reason: '金额列优先于读数推算');
      });
    });
  });

  group('端到端：CSV → 预览 → 写入', () {
    test('样例 CSV 全链路（2 行历史 + 1 行库内重复跳过）', () async {
      final id = await seedContract();
      // 库里先有一笔 2026-08 账单（模拟用户已记过 8 月）
      await svc.writeImport(id, [
        ImportRow(month: DateTime(2026, 8), rentCents: 260000, waterCents: 5500),
      ]);

      const csv = '月份,房租,水费,电费,固定费用,状态,备注\n'
          '2026-07,2600,54.4,140.1,30,已交,房东少收50\n'
          '2026-08,2600,55,141,30,已交,\n'
          '2026-06,2600,48.2,120.5,,已交,\n';
      final parsed = svc.parseCsv(csv);
      final cols = ImportService.mapHeaders(parsed.headers);
      final rows = <ImportRow?>[];
      for (var i = 0; i < parsed.rows.length; i++) {
        rows.add(svc.rowFromCsvRow(
          cols: cols,
          cells: parsed.rows[i],
          sourceLine: i + 2,
          waterPrice: 5.5,
          elecPrice: 1.2,
        ));
      }
      final keys = await svc.existingMonthKeys(id);
      final preview = previewImport(rows: rows, existingMonthKeys: keys);

      expect(preview.writable, 2, reason: '2026-08 重复跳过，07/06 可写');
      expect(preview.duplicates, 1, reason: 'duplicates 是计数（2026-08 一行）');

      final writableRows = preview.checks
          .where((c) => c.ok)
          .map((c) => c.row!)
          .where((r) => !keys.contains(monthKey(r.month)))
          .toList();
      final written = await svc.writeImport(id, writableRows);
      expect(written, 2);

      final bills =
          await (db.select(db.bills)..where((t) => t.contractId.equals(id))).get();
      expect(bills.length, 3); // 08(原有) + 07 + 06
      final july = bills.firstWhere((b) => b.note == '房东少收50');
      expect(july.fixedCents, 3000);
      expect(july.totalCents, 260000 + 5440 + 14010 + 3000);
    });
  });
}
