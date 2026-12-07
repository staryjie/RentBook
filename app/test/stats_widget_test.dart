import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:rentbook/providers/providers.dart';
import 'package:rentbook/ui/stats/stats_page.dart';
import 'package:rentbook/data/app_database.dart';

void main() {
  testWidgets('StatsPage 渲染统计卡、时间窗/口径切换与空态图表卡', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          // 统计口径依赖合同流；测试固定为「无合同」避免 StreamProvider 异步抖动
          statsActiveContractIdProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(home: StatsPage()),
      ),
    );
    await tester.pumpAndSettle();

    // 统计卡（空库 → 0 值）
    expect(find.textContaining('已交'), findsWidgets);
    expect(find.textContaining('待交'), findsWidgets);
    // F-30 时间窗切换控件
    expect(find.text('近12期'), findsOneWidget);
    expect(find.text('近24期'), findsOneWidget);
    // F-35 口径切换按钮（默认当前合同）
    expect(find.text('当前合同 ▾'), findsOneWidget);

    // 切换时间窗到「近24期」：柱状图卡标题的 trailing 应同步显示
    await tester.tap(find.text('近24期'));
    await tester.pumpAndSettle();
    expect(find.text('近 24 期'), findsOneWidget);

    // 切换口径到「全部历史」
    await tester.tap(find.text('当前合同 ▾'));
    await tester.pumpAndSettle();
    expect(find.text('全部历史 ▾'), findsOneWidget);

    // 空数据提示（柱状图在可视区；折线卡需滚动后可见）
    expect(find.text('暂无账单数据'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('暂无抄表数据'), findsWidgets);
    await db.close();
  });
}
