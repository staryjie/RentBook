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
}
