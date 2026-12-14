/// F39 录读数页 widget 测试：读数低于基线不再强制改数/换表/估读，
/// 直接按用户输入记录，用量从 0 起算。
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

  testWidgets('F42：卡片右上角标签固定显示「上期 XXX」，不再出现「基线 XXX」', (tester) async {
    final id = await seed();
    await tester.pumpWidget(host(id));
    await settle(tester);

    // seed 中水表上次读数 1080 → 标签应为「上期 1080」
    expect(find.text('上期 1080'), findsOneWidget,
        reason: '上期读数标签统一用「上期」，方便对照避免填小');
    expect(find.text('基线 1080'), findsNothing,
        reason: 'F42：不再显示「基线」字样');
  });

  testWidgets('读数低于基线：不弹强制换表/估读框，预览按从 0 起算显示 1050 m³', (tester) async {
    final id = await seed();
    await tester.pumpWidget(host(id));
    await settle(tester);

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2), reason: '水表 + 电表两个读数框');
    // 基线水表 1080，录入 1050（回退）
    await tester.enterText(fields.at(0), '1050');
    await settle(tester);

    // F39：预览卡显示用量 = 1050 m³（billableUsage 从 0 起算），而不是 null/负号
    expect(find.textContaining('1050 m³'), findsOneWidget,
        reason: '回退读数按本期读数本身计费');

    // 生成账单 → 确认生成：不应再出现「读数低于上期」强制弹窗
    final genBtn = find.text('生成账单', skipOffstage: false);
    await tester.ensureVisible(genBtn);
    await settle(tester);
    await tester.tap(genBtn, warnIfMissed: false);
    await settle(tester);
    expect(find.text('确认生成'), findsOneWidget);
    await tester.tap(find.text('确认生成'));
    await settle(tester);

    expect(find.textContaining('水表读数低于上期'), findsNothing,
        reason: 'F39：不再强制改数/换表/估读');
    expect(find.text('按估读录入'), findsNothing);

    // 数据库按用户录入的原值记录（本期账期内替换那条）
    final rows = await (db.select(db.meterEvents)
          ..where((t) =>
              t.contractId.equals(id) & t.kind.equalsValue(MeterKind.water)))
        .get();
    expect(rows.any((r) => r.reading == 1050), isTrue,
        reason: '读数按用户输入的 1050 原样记录');
  });
}
