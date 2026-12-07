/// F-10/F-11 录读数页 widget 测试：新读数低于基线 → 弹「换表 / 估读」例外流程
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/providers/providers.dart';
import 'package:rentbook/ui/bills/meter_entry_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async => db.close());

  Widget host(int contractId) => ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(home: MeterEntryPage(contractId: contractId)),
      );

  Future<int> seed() async {
    final id = await db.createContract(ContractsCompanion.insert(
      title: '测试合同',
      monthlyRentCents: 260000,
      startDate: DateTime(2026, 11, 14),
      endDate: DateTime(2027, 11, 14),
      paymentDay: const Value(15),
      status: ContractDbStatus.active,
    ));
    await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
          contractId: id,
          monthlyRentCents: 260000,
          waterUnitPrice: 5.5,
          elecUnitPrice: 1.2,
          effectiveFrom: DateTime(2026, 11, 14),
        ));
    // 上期基线：水表 1080（previous=1000）
    await db.into(db.meterEvents).insert(MeterEventsCompanion.insert(
          contractId: id,
          kind: MeterKind.water,
          reading: 1080,
          previousReading: 1000,
          readingDate: DateTime(2026, 11, 20),
        ));
    return id;
  }

  /// 弹窗动画持续（backdrop filter）会让 pumpAndSettle 超时，固定泵帧即可
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  testWidgets('读数低于基线 → 弹换表/估读两选项，选估读 → 估算读数弹窗', (tester) async {
    final id = await seed();
    await tester.pumpWidget(host(id));
    await settle(tester);

    // 第一个 TextField 是水表读数框（无 label，仅 hint「输入本期读数」）
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2), reason: '水表 + 电表两个读数框');
    await tester.enterText(fields.at(0), '1050');
    await settle(tester);

    // 生成账单 → 确认生成（确认弹窗 sh-gen）→ 触发 _save 的基线校验
    final genBtn = find.text('生成账单', skipOffstage: false);
    expect(genBtn, findsOneWidget);
    await tester.ensureVisible(genBtn);
    await settle(tester);
    await tester.tap(genBtn, warnIfMissed: false);
    await settle(tester);
    expect(find.text('确认生成'), findsOneWidget);
    await tester.tap(find.text('确认生成'));
    await settle(tester);

    // F-10/F-11：低于基线弹窗出现
    expect(find.textContaining('水表读数低于上期'), findsOneWidget);
    expect(find.text('换表登记'), findsOneWidget);
    expect(find.text('按估读录入'), findsOneWidget);

    // 选估读 → 估算读数弹窗
    await tester.tap(find.text('按估读录入'));
    await settle(tester);
    expect(find.text('估读本期读数'), findsOneWidget);
    expect(find.text('确认估读'), findsOneWidget);

    // 估算读数预填为基线 1080.0，输入更低值应被拦住并提示
    final estimateField = find.byWidgetPredicate((w) =>
        w is TextField && (w.decoration?.labelText ?? '').contains('估算读数'));
    expect(estimateField, findsOneWidget);
    await tester.enterText(estimateField, '1000');
    await tester.tap(find.text('确认估读'));
    await settle(tester);
    expect(find.textContaining('估读读数不能低于上期基线', skipOffstage: false),
        findsOneWidget,
        reason: '估读读数必须 >= 基线，否则负用量');
  });
}
