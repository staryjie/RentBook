/// M7 导入 UI 测试 —— 分流首屏 / CSV 向导（跳过文件选择）/ 手动补录
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/import_service.dart';
import 'package:rentbook/providers/providers.dart';
import 'package:rentbook/ui/import/import_page.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async => db.close());

  Widget host(Widget child) => ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          importServiceProvider.overrideWithValue(ImportService(db)),
        ],
        child: MaterialApp(home: child),
      );

  testWidgets('ImportPage 渲染两个入口卡', (tester) async {
    await tester.pumpWidget(host(const ImportPage()));
    await tester.pumpAndSettle();
    expect(find.text('从 CSV 导入'), findsOneWidget);
    expect(find.text('手动补录一条'), findsOneWidget);
    expect(find.textContaining('三种月份写法'), findsOneWidget);
  });

  testWidgets('CsvImportPage 注入 CSV → 映射确认 → 预览', (tester) async {
    const csv = '月份,房租,水费,电费,状态\n'
        '2026-07,2600,54.4,140.1,已交\n'
        '2026-08,2600,55,141,已交\n';
    await tester.pumpWidget(host(const CsvImportPage(injectedCsv: csv)));
    await tester.pumpAndSettle();

    // 映射步骤：月份/房租已识别
    expect(find.text('列映射确认'), findsOneWidget);
    expect(find.textContaining('月份（必填）'), findsOneWidget);
    expect(find.textContaining('房租（必填）'), findsOneWidget);

    // 下一步：预览（无合同 → existingMonthKeys 为空，2 行可写）
    await tester.tap(find.text('下一步：预览'));
    await tester.pumpAndSettle();
    expect(find.textContaining('可写入 2'), findsOneWidget);
    expect(find.textContaining('错误 0'), findsOneWidget);
  });

  testWidgets('无合同时点导入 → 回到映射步并显示红字提示（真机回归 bug）', (tester) async {
    const csv = '月份,房租,水费,电费,状态\n'
        '2026-07,2600,54.4,140.1,已交\n';
    await tester.pumpWidget(host(const CsvImportPage(injectedCsv: csv)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('下一步：预览'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('导入 1 条'));
    await tester.pumpAndSettle();

    expect(find.textContaining('未找到合同'), findsOneWidget);
  });

  testWidgets('ManualEntryPage 输入联动合计', (tester) async {
    await tester.pumpWidget(host(const ManualEntryPage()));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextField, '月份（如 2026-07）'), '2026-07');
    await tester.enterText(
        find.widgetWithText(TextField, '房租（元）'), '2600');
    await tester.pump();
    expect(find.byKey(const ValueKey('manual-total')), findsOneWidget);
    // 房租 2600 元 → ¥2,600.00
    expect(find.text('¥2,600.00'), findsOneWidget);
  });

  testWidgets('ManualEntryPage 读数输入框渲染（M8 水电趋势补全）', (tester) async {
    await tester.pumpWidget(host(const ManualEntryPage()));
    await tester.pumpAndSettle();

    expect(find.text('🛠 抄表读数（可选）'), findsOneWidget);
    expect(find.text('水表读数'), findsOneWidget);
    expect(find.text('电表读数'), findsOneWidget);
  });
}
