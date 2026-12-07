import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:rentbook/providers/providers.dart';
import 'package:rentbook/ui/stats/stats_page.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/core/money.dart';
import 'package:rentbook/domain/stats_engine.dart';

void main() {
  group('monthLabelAt（点柱索引→月份映射）', () {
    final data = [
      const MonthlyAgg(label: '2026-11', rentCents: 1, waterCents: 0,
          elecCents: 0, fixedCents: 0, totalCents: 1),
      const MonthlyAgg(label: '2026-12', rentCents: 1, waterCents: 0,
          elecCents: 0, fixedCents: 0, totalCents: 1),
    ];
    test('合法索引返回对应月份', () {
      expect(monthLabelAt(0, data), '2026-11');
      expect(monthLabelAt(1, data), '2026-12');
    });
    test('越界索引返回 null', () {
      expect(monthLabelAt(-1, data), isNull);
      expect(monthLabelAt(2, data), isNull);
    });
  });

  group('MonthBillsSheet（点柱弹出的当月账单列表）', () {
    StatsBill bill(int id, DateTime due, int cents, bool paid) => StatsBill(
          id: id, contractId: 1, dueDate: due,
          rentCents: cents, waterCents: 0, elecCents: 0, fixedCents: 0,
          totalCents: cents, paid: paid,
        );

    testWidgets('渲染标题与账单列表（已交/待交不同图标）', (tester) async {
      final bills = [
        bill(1, DateTime(2026, 11, 14), 273000, true),
        bill(2, DateTime(2026, 11, 20), 260000, false),
      ];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: MonthBillsSheet(
            label: '2026-11', bills: bills, onPick: (_) {},
          ),
        ),
      ));

      expect(find.text('2026-11 账单（2 张）'), findsOneWidget);
      expect(find.text('交租日 11月14日 · ${formatCents(273000)}'), findsOneWidget);
      expect(find.text('交租日 11月20日 · ${formatCents(260000)}'), findsOneWidget);
      expect(find.text('已交'), findsOneWidget);
      expect(find.text('待交'), findsOneWidget);
    });

    testWidgets('点某条回传对应账单 id', (tester) async {
      final picked = <int>[];
      final bills = [
        bill(1, DateTime(2026, 11, 14), 273000, true),
        bill(2, DateTime(2026, 11, 20), 260000, false),
      ];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: MonthBillsSheet(
            label: '2026-11', bills: bills, onPick: (b) => picked.add(b.id),
          ),
        ),
      ));

      await tester.tap(find.byKey(const ValueKey('bill-2')));
      await tester.pumpAndSettle();
      expect(picked, [2]);
    });
  });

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
