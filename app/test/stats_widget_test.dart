import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:rentbook/providers/providers.dart';
import 'package:rentbook/ui/stats/stats_page.dart';
import 'package:rentbook/data/app_database.dart';

void main() {
  testWidgets('StatsPage 渲染统计卡与空态图表卡', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: StatsPage()),
      ),
    );
    await tester.pumpAndSettle();
    // 统计卡（空库 → 0 值）
    expect(find.textContaining('已交'), findsWidgets);
    expect(find.textContaining('待交'), findsWidgets);
    // 空数据提示
    expect(find.text('暂无账单数据'), findsOneWidget);
    expect(find.text('暂无抄表数据'), findsOneWidget);
    // 金额/用量切换段控件存在
    expect(find.text('金额'), findsOneWidget);
    expect(find.text('用量'), findsOneWidget);
    await db.close();
  });
}
