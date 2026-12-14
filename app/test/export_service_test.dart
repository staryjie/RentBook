/// ExportService 单元测试 —— CSV 格式/BOM/转义 + JSON 备份恢复往返（M6）
/// + 2026-12 数据完整性回归：空壳备份拒清库（P0）、附件打包/路径重映射、
///   无抄表事件账单分享补水电明细行。
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/billing_repository.dart';
import 'package:rentbook/data/export_service.dart';
import 'package:rentbook/domain/export_builder.dart';
import 'package:rentbook/domain/period_mode.dart';

void main() {
  late AppDatabase db;
  late ExportService svc;
  late BillingRepository billing;
  late int contractId;
  late int periodId;
  late Directory tmp;
  late Directory photosDir;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tmp = await Directory.systemTemp.createTemp('rentbook_test');
    photosDir = await Directory.systemTemp.createTemp('rentbook_photos');
    svc = ExportService(db,
        tempDirResolver: () => tmp.path,
        photosDirResolver: () => photosDir.path);
    billing = BillingRepository(db);
    contractId = await db.createContract(ContractsCompanion.insert(
      title: '测试公寓, 801', // 故意含逗号：验证 CSV 转义
      monthlyRentCents: 260000,
      startDate: DateTime(2026, 1, 15),
      endDate: DateTime(2026, 12, 15),
      status: ContractDbStatus.active,
      // 备份往返用例沿用旧「短首期」口径：自然月折算下首期 1.15~1.31 共 17 天
      periodMode: const Value(PeriodMode.calendar),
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

  group('CSV 导出范围过滤', () {
    /// 再造一份合同并生成一条账单，用于制造「另一合同 / 另一年」数据
    Future<int> addContractWithBill({
      required String title,
      required int year,
    }) async {
      final id = await db.createContract(ContractsCompanion.insert(
        title: title,
        monthlyRentCents: 300000,
        startDate: DateTime(year, 1, 1),
        endDate: DateTime(year, 12, 31),
        status: ContractDbStatus.active,
      ));
      await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
            contractId: id,
            monthlyRentCents: 300000,
            waterUnitPrice: 5.5,
            elecUnitPrice: 1.2,
            effectiveFrom: DateTime(year, 1, 1),
          ));
      await billing.ensurePeriods(id);
      final period = (await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get())
          .first;
      await billing.generateBill(period.id);
      return id;
    }

    /// 读回 CSV 行：去掉 BOM 与尾换行，按行统计（表头 + N 条账单）
    Future<List<String>> readCsvLines(String path) async {
      final raw = await File(path).readAsString();
      return raw.replaceFirst('\uFEFF', '').trim().split('\n');
    }

    test('exportBillsCsv(contractId:) 只导指定合同的账单', () async {
      await billing.generateBill(periodId); // 合同 A：1 条 2026 年账单
      final otherId = await addContractWithBill(title: '另一套房', year: 2025);

      final allLines = await readCsvLines(await svc.exportBillsCsv());
      expect(allLines.length, 3, reason: '无参数保持全量：表头 + 2 条账单');

      final scopedLines =
          await readCsvLines(await svc.exportBillsCsv(contractId: otherId));
      expect(scopedLines.length, 2, reason: '按合同过滤后只剩 1 条账单');
      expect(scopedLines[1], contains('另一套房'));
      expect(scopedLines[1], isNot(contains('测试公寓')));
    });

    test('exportBillsCsv(year:) 只导指定账期年份的账单', () async {
      await billing.generateBill(periodId); // 合同 A：1 条 2026 年账单
      await addContractWithBill(title: '2025 老房', year: 2025);

      final allLines = await readCsvLines(await svc.exportBillsCsv());
      expect(allLines.length, 3);

      final lines2025 = await readCsvLines(await svc.exportBillsCsv(year: 2025));
      expect(lines2025.length, 2, reason: '2025 年仅 1 条账单');
      expect(lines2025[1], contains('2025 老房'));

      final lines2026 = await readCsvLines(await svc.exportBillsCsv(year: 2026));
      expect(lines2026.length, 2, reason: '2026 年仅 setUp 合同的 1 条账单');
      expect(lines2026[1], contains('测试公寓'));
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

    test('monthlyBillText 分享选项：室友版隐藏合同标题/备注/调整', () async {
      final billId = await billing.generateBill(periodId);
      await db.into(db.roommates).insert(RoommatesCompanion.insert(
            contractId: contractId,
            name: '小林',
          ));
      await billing.adjustBill(billId, -5000, note: '内部备注');
      await (db.update(db.bills)..where((t) => t.id.equals(billId)))
          .write(const BillsCompanion(note: Value('合同备注')));

      final roommateText = await svc.monthlyBillText(
        billId,
        options: const ShareOptions(roommateVersion: true),
      );
      expect(roommateText, contains('合租分摊月账单'));
      expect(roommateText, isNot(contains('测试公寓')));
      expect(roommateText, isNot(contains('合同备注')));
      expect(roommateText, isNot(contains('内部备注')));
      expect(roommateText, isNot(contains('📝 null')), reason: '无备注时不输出 null 占位');

      final cleanText = await svc.monthlyBillText(
        billId,
        options: const ShareOptions(includeAdjustments: false),
      );
      expect(cleanText, contains('测试公寓'));
      expect(cleanText, contains('合同备注'));
      expect(cleanText, isNot(contains('➖ 减免')), reason: '关闭调整后不输出减免行');
    });

    test('CSV 导入账单无抄表事件时仍输出水费/电费明细行（明细合计对齐）', () {
      final text = buildMonthlyBillText((
        contractTitle: '测试公寓',
        periodStart: DateTime(2026, 11, 1),
        periodEnd: DateTime(2026, 11, 30),
        dueDate: DateTime(2026, 12, 15),
        rentCents: 260000,
        waterCents: 3300,
        elecCents: 8400,
        fixedCents: 0,
        adjustCents: 0,
        totalCents: 271700,
        statusLabel: 'paid',
        meterLines: const [], // 无抄表事件
        splits: const [],
        note: null,
      ));
      expect(text, contains('💧 水费：¥33.00'));
      expect(text, contains('⚡ 电费：¥84.00'));
      expect(text, contains('应付合计：¥2,717.00'));
    });
  });

  group('JSON 备份/恢复', () {
    test('exportBackup 13 表全量且 JSON 可解析', () async {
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
      expect(map['version'], db.schemaVersion);
      final tables = map['tables'] as Map<String, dynamic>;
      expect(tables.length, 13);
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
      // calendar 口径首期 1.15~1.31 共 17 天 → 折算 260000 × 17 / 30 = 147333
      expect(bills.single.rentCents, 147333);
      expect(bills.single.totalCents, 147333 - 12350);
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

    test('restoreBackup：P0 防误清库——缺 tables / 空壳备份拒绝且不改动现有数据', () async {
      await billing.generateBill(periodId);
      final before = (await db.select(db.bills).get()).length;
      expect(before, greaterThan(0));

      // 空壳：只有 app+version（审核复现的清库载荷）
      await expectLater(
        svc.restoreBackup(jsonEncode({'app': 'RentBook', 'version': 5})),
        throwsFormatException,
      );
      // tables 值非数组
      await expectLater(
        svc.restoreBackup(jsonEncode({
          'app': 'RentBook', 'version': 5, 'tables': {'bills': 'oops'}
        })),
        throwsFormatException,
      );
      // 无可识别表
      await expectLater(
        svc.restoreBackup(jsonEncode({
          'app': 'RentBook', 'version': 5, 'tables': {'unknown': []}
        })),
        throwsFormatException,
      );
      // 关键：拒绝后现有账单未被清空
      expect((await db.select(db.bills).get()).length, before,
          reason: '任何拒绝分支都不得进事务清库');
    });

    test('restoreBackup：恢复后 foreign_keys 保持开启（P2 外键修复守护）', () async {
      // 走一次真实备份→恢复，覆盖清库重灌全路径
      await billing.generateBill(periodId);
      final path = await svc.exportBackup();
      await svc.restoreBackup(File(path).readAsStringSync());

      // PRAGMA foreign_keys 是「连接级」开关：必须在 restoreBackup 实际用的这条连接上读，
      // 才能抓到「恢复期间临时关外键、结束忘重开」；另开内存库只会因 beforeOpen 恒为 ON。
      final rows = await db.customSelect('PRAGMA foreign_keys').get();
      expect(rows.single.read<int>('foreign_keys'), 1,
          reason: '恢复完成后外键约束必须仍开启，否则后续写入会产生 contractId=0 之类孤儿行');

      // 同时在独立的新 AppDatabase 连接上验证 beforeOpen 每次连接都显式开启外键
      // 两个库各用独立 NativeDatabase.memory()，无共享 executor 竞态；仅构造瞬间
      // 关掉 drift 的「多实例」告警，避免污染测试输出。
      final prevWarn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final fresh = AppDatabase.forTesting(NativeDatabase.memory());
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = prevWarn;
      try {
        final freshRows = await fresh.customSelect('PRAGMA foreign_keys').get();
        expect(freshRows.single.read<int>('foreign_keys'), 1,
            reason: '新连接打开时应由 MigrationStrategy.beforeOpen 开启外键');
      } finally {
        await fresh.close();
      }
    });

    test('restoreBackup：显式 id 重灌后同步 sqlite_sequence 高水位（新行不复用旧 id）', () async {
      await billing.generateBill(periodId);
      final path = await svc.exportBackup();
      final map = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      final bills =
          (map['tables'] as Map<String, dynamic>)['bills'] as List<dynamic>;
      expect(bills, isNotEmpty);
      // 模拟旧设备备份：账单 id 已用到 100
      (bills.first as Map<String, dynamic>)['id'] = 100;

      await svc.restoreBackup(jsonEncode(map));

      expect((await db.select(db.bills).getSingle()).id, 100,
          reason: '备份中的显式 id 应原样恢复');
      // 恢复已清掉 sqlite_sequence 并按显式 id 重建高水位：新账单必须从 101 起，
      // 否则会复用已占用的 id 触发主键冲突（守护 P2 自增序列同步修复）。
      final newId = await db.into(db.bills).insert(BillsCompanion.insert(
            contractId: contractId,
            periodId: periodId,
            rentCents: 1000,
            totalCents: 1000,
            status: BillDbStatus.pending,
          ));
      expect(newId, greaterThanOrEqualTo(101),
          reason: '只灌表数据未同步 sqlite_sequence 时，新行会复用已用过的 id');
    });

    test('restoreBackup：备份中为空的表重置自增高水位（真正守护 sqlite_sequence 清理）', () async {
      // 显式 id 重灌本身就会把 seq 抬到该 id，所以「>=101」用例即使删掉
      // DELETE FROM sqlite_sequence 也会通过。真正会因缺该行而回归的是下面场景：
      // 本机曾有 id=100 的抄表记录随后删除——表为空但 sqlite_sequence 仍停在 100。
      final staleId = await db.into(db.meterEvents).insert(
            MeterEventsCompanion.insert(
              id: const Value(100),
              contractId: contractId,
              kind: MeterKind.water,
              reading: 1086.4,
              previousReading: 1075.6,
              readingDate: DateTime(2026, 1, 31),
            ),
          );
      expect(staleId, 100);
      await (db.delete(db.meterEvents)).go();

      // 这份备份里 meter_events 为空；恢复时必须把旧高水位清掉
      final path = await svc.exportBackup();
      await svc.restoreBackup(File(path).readAsStringSync());
      expect(await db.select(db.meterEvents).get(), isEmpty);

      final newId = await db.into(db.meterEvents).insert(
            MeterEventsCompanion.insert(
              contractId: contractId,
              kind: MeterKind.water,
              reading: 1086.4,
              previousReading: 1075.6,
              readingDate: DateTime(2026, 2, 28),
            ),
          );
      expect(newId, 1,
          reason: '备份中无该表数据时恢复应重置自增高水位，否则新行从旧 101 跳号');
    });

    test('backup 附件打包：照片写回沙盒并重写 meter_photos.filePath', () async {
      // 造一张"旧设备"照片（在 tmp 之外，模拟旧沙盒绝对路径）
      final oldPhoto = File('${photosDir.path}${Platform.pathSeparator}old_meter.jpg');
      await oldPhoto.writeAsBytes([1, 2, 3, 4, 5]);
      final meterId = await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
            contractId: contractId,
            kind: MeterKind.water,
            reading: 1086.4,
            previousReading: 1075.6,
            readingDate: DateTime(2026, 1, 31),
          ));
      final photoId = await db.into(db.meterPhotos).insert(MeterPhotosCompanion.insert(
            meterEventId: meterId,
            filePath: oldPhoto.path,
            takenAt: DateTime(2026, 1, 31),
          ));

      final path = await svc.exportBackup();
      final map = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      final files = map['files'] as Map<String, dynamic>;
      expect(files.containsKey(oldPhoto.path), isTrue, reason: '备份应打包照片 base64');

      // 模拟换机：删掉原照片 + 用新 photosDir 恢复
      await oldPhoto.delete();
      await (db.delete(db.meterPhotos)).go();
      await (db.delete(db.meterEvents)).go();
      await svc.restoreBackup(jsonEncode(map));

      final restored = await (db.select(db.meterPhotos)
            ..where((t) => t.id.equals(photoId)))
          .getSingleOrNull();
      expect(restored, isNotNull);
      expect(restored!.filePath, isNot(oldPhoto.path), reason: '路径应重映射到新沙盒');
      expect(File(restored.filePath).existsSync(), isTrue, reason: '新路径文件应存在');
      expect(File(restored.filePath).readAsBytesSync(), [1, 2, 3, 4, 5]);
    });
  });
}
