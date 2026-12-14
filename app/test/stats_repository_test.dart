import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/stats_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late StatsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = StatsRepository(db);
  });

  tearDown(() async => db.close());

  Future<int> seedContract(String title) => db.createContract(ContractsCompanion.insert(
        title: title,
        monthlyRentCents: 260000,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2027, 1, 1),
        status: ContractDbStatus.active,
      ));

  Future<void> seedBill(int contractId, DateTime due, int rent) async {
    final periodId = await db.into(db.billingPeriods).insert(BillingPeriodsCompanion.insert(
          contractId: contractId,
          periodStart: DateTime(due.year, due.month, 1),
          periodEnd: DateTime(due.year, due.month + 1, 0, 23, 59, 59),
          dueDate: due,
        ));
    await db.into(db.bills).insert(BillsCompanion.insert(
          contractId: contractId,
          periodId: periodId,
          rentCents: rent,
          totalCents: rent,
          status: BillDbStatus.paid,
        ));
  }

  test('F-35 loadBills 按 contractId 过滤；contractId=null 返回全部', () async {
    final a = await seedContract('合同A');
    final b = await seedContract('合同B');
    await seedBill(a, DateTime(2026, 11, 15), 260000);
    await seedBill(b, DateTime(2026, 11, 15), 150000);

    final onlyA = await repo.loadBills(months: 0, contractId: a);
    expect(onlyA.length, 1);
    expect(onlyA.first.rentCents, 260000);

    final all = await repo.loadBills(months: 0);
    expect(all.length, 2);
  });

  test('F-30 loadBills months 窗口过滤（months<=0 全部）', () async {
    final a = await seedContract('合同A');
    await seedBill(a, DateTime(2020, 1, 15), 100000);
    await seedBill(a, DateTime(DateTime.now().year, DateTime.now().month, 15), 200000);

    final recent = await repo.loadBills(months: 12);
    expect(recent.length, 1);
    expect(recent.first.rentCents, 200000);

    final all = await repo.loadBills(months: 0);
    expect(all.length, 2);
  });

  test('F-35 loadMeters 按 contractId 过滤并回填 contractId', () async {
    final a = await seedContract('合同A');
    final b = await seedContract('合同B');
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: a,
          kind: MeterKind.water,
          reading: 1086.4,
          previousReading: 1075.6,
          readingDate: DateTime(2026, 11, 14),
        ));
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: b,
          kind: MeterKind.electricity,
          reading: 4521.3,
          previousReading: 4398.8,
          readingDate: DateTime(2026, 11, 14),
        ));

    final onlyB = await repo.loadMeters(months: 0, contractId: b);
    expect(onlyB.length, 1);
    expect(onlyB.first.contractId, b);
    expect(onlyB.first.usage, closeTo(122.5, 0.01));

    final all = await repo.loadMeters(months: 0);
    expect(all.length, 2);
  });

  test('F39 换表底数 newMeterBase=0 仍算用量（统计批审计 #1）', () async {
    // 审计 #1：原统计口径 newMeterBase ?? previousReading 会把 0 当“无值”，
    // 退回 previousReading（这里若写 1075.6 会得负用量）。底数 0 必须算 12.6−0。
    final c = await seedContract('换表合同');
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: c,
          kind: MeterKind.water,
          reading: 12.6,
          previousReading: 1075.6,
          newMeterBase: const Value(0.0),
          readingDate: DateTime(2026, 12, 1),
        ));

    final rows = await repo.loadMeters(months: 0, contractId: c);
    expect(rows.length, 1);
    expect(rows.single.usage, isNotNull);
    expect(rows.single.usage, closeTo(12.6, 0.001));
  });

  test('M8 无底数且 previousReading=0 → usage=null（首装无基线，不虚增）', () async {
    final c = await seedContract('首装合同');
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: c,
          kind: MeterKind.water,
          reading: 12.6,
          previousReading: 0,
          readingDate: DateTime(2026, 12, 1),
        ));

    final rows = await repo.loadMeters(months: 0, contractId: c);
    expect(rows.length, 1);
    expect(rows.single.usage, isNull); // 不把首装读数当用量
  });

  test('F39 有底数且读数回退：按 billableUsage 从 0 起算，不为负', () async {
    // billableUsage(80, 100) = 80（回退按本期读数本身），
    // 不能是 -20，也不能是 100−80=20。
    final c = await seedContract('回退合同');
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: c,
          kind: MeterKind.electricity,
          reading: 80,
          previousReading: 100,
          newMeterBase: const Value(100.0),
          readingDate: DateTime(2026, 12, 1),
        ));

    final rows = await repo.loadMeters(months: 0, contractId: c);
    expect(rows.length, 1);
    expect(rows.single.usage, closeTo(80, 0.001));
    expect(rows.single.usage, greaterThanOrEqualTo(0));
  });
}
