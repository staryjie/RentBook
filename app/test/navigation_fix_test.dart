// 导航回归：F37 反馈 4 项的 widget 级防回归测试。
// 1) router 在 Provider 中缓存为同一实例（防 rebuild 重建导航栈）
// 2) 编辑合同页显式返回键存在，点击后回到合同详情（不再退出 App）
// 3) 首页右上角「＋ 录读数」常驻 + 待办/补录卡可点击跳转
// 4) 切换主题后仍停留在当前页（不跳首页）
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:rentbook/core/router.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/billing_repository.dart';
import 'package:rentbook/main.dart';
import 'package:rentbook/providers/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async => db.close());

  /// 建一份进行中合同（覆盖今天，交租日 25 号），供首页与合同详情渲染。
  Future<int> seedActiveContract() async {
    final id = await db.createContract(ContractsCompanion.insert(
      title: '回归测试合同',
      monthlyRentCents: 260000,
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2027, 12, 31),
      paymentDay: const Value(25),
      depositCents: const Value(200000),
      status: ContractDbStatus.active,
    ));
    await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
          contractId: id,
          monthlyRentCents: 260000,
          waterUnitPrice: 5.5,
          elecUnitPrice: 1.2,
          effectiveFrom: DateTime(2026, 1, 1),
        ));
    await BillingRepository(db).ensurePeriods(id, lookAheadDays: 60);
    return id;
  }

  Widget scopedRouterHost(GoRouter router) => ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(routerConfig: router),
      );

  /// 测试结束前主动卸载 widget 树并 pump 完残留帧：
  /// drift 的 StreamQueryStore 在 ProviderScope dispose 时会排一个 0ms timer，
  /// 不消费它 flutter_test 会报 "A Timer is still pending"。
  Future<void> settleAndUnmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  group('router 缓存（主题 rebuild 不丢导航栈）', () {
    test('appRouterProvider 缓存同一实例', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(identical(container.read(appRouterProvider),
              container.read(appRouterProvider)),
          isTrue);
    });

    testWidgets('RentBookApp 切换主题后 router 实例不变且当前页保留', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          themeModeProvider.overrideWith(_TestThemeModeNotifier.new),
        ],
        child: const RentBookApp(),
      ));
      await tester.pumpAndSettle();

      final container =
          ProviderScope.containerOf(tester.element(find.byType(RentBookApp)));
      final router = container.read(appRouterProvider);
      router.go('/me');
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/me');

      await container.read(themeModeProvider.notifier).set(ThemeMode.dark);
      await tester.pumpAndSettle();

      expect(identical(container.read(appRouterProvider), router), isTrue);
      expect(router.state.uri.toString(), '/me');
      expect(find.text('我的'), findsWidgets);

      await settleAndUnmount(tester);
    });
  });

  group('编辑合同页返回键', () {
    testWidgets('有返回键，点击回到合同详情（不退出 App）', (tester) async {
      final id = await seedActiveContract();
      final router = buildRouter();
      await tester.pumpWidget(scopedRouterHost(router));
      await tester.pumpAndSettle();

      router.go('/contracts/$id');
      await tester.pumpAndSettle();
      router.push('/contracts/$id/edit');
      await tester.pumpAndSettle();

      expect(find.text('编辑合同'), findsOneWidget);
      expect(find.byTooltip('返回'), findsOneWidget);

      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/contracts/$id');

      await settleAndUnmount(tester);
    });
  });

  group('首页入口与待办卡点击', () {
    testWidgets('有进行中合同时右上角常驻「＋ 录读数」', (tester) async {
      await seedActiveContract();
      final router = buildRouter();
      await tester.pumpWidget(scopedRouterHost(router));
      await tester.pumpAndSettle();

      expect(find.text('＋ 录读数'), findsOneWidget);

      await settleAndUnmount(tester);
    });

    testWidgets('点「＋ 录读数」进入录读数页', (tester) async {
      final id = await seedActiveContract();
      final router = buildRouter();
      await tester.pumpWidget(scopedRouterHost(router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('＋ 录读数'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/bills/meter/$id');

      await settleAndUnmount(tester);
    });

    testWidgets('待办卡可点击跳转录读数页（_Card onTap 回归）', (tester) async {
      await seedActiveContract();
      final router = buildRouter();
      await tester.pumpWidget(scopedRouterHost(router));
      await tester.pumpAndSettle();

      // 待办卡：录入本期读数 → 录读数页
      expect(find.text('📝 待办：录入本期读数'), findsOneWidget);
      await tester.tap(find.text('📝 待办：录入本期读数'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), contains('/bills/meter/'));

      await settleAndUnmount(tester);
    });

    testWidgets('补录卡可点击跳转导入页（_Card onTap 回归）', (tester) async {
      await seedActiveContract();
      final router = buildRouter();
      await tester.pumpWidget(scopedRouterHost(router));
      await tester.pumpAndSettle();

      // 账期已建但无账单 → 显示补录引导卡；卡片在 ListView 视口外，先滚动
      await tester.scrollUntilVisible(
        find.text('📥 补录历史账单', skipOffstage: false),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('📥 补录历史账单'), findsOneWidget);
      await tester.tap(find.text('📥 补录历史账单'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/import');

      await settleAndUnmount(tester);
    });
  });
  group('录读数 → 换表登记 入口（F43 push 保栈）', () {
    testWidgets('点击换表引导文案后 push（可返回录读数页，不清栈）', (tester) async {
      final id = await seedActiveContract();
      final router = buildRouter();
      await tester.pumpWidget(scopedRouterHost(router));
      await tester.pumpAndSettle();

      router.go('/bills/meter/$id');
      await tester.pumpAndSettle();

      final link = find.text('🔁 换了新表？点此登记底数，读数才准确 ›',
          skipOffstage: false);
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(router.state.uri.toString(), '/contracts/$id/meter-replace');
      // push 保栈：换表页有返回箭头，点击后回到录读数页
      expect(find.byTooltip('返回'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/bills/meter/$id');

      await settleAndUnmount(tester);
    });
  });
}

/// 测试用主题 notifier：不读写 SharedPreferences，避免插件缺失异常。
class _TestThemeModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.system;

  @override
  Future<void> set(ThemeMode mode) async => state = mode;
}
