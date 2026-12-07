/// RentBook —— 租客自用的房租水电记录与分析 App
///
/// 入口：Riverpod Scope + go_router + 品牌主题（DESIGN.md §8 方案A清爽账本蓝）。
/// 通知初始化（flutter_local_notifications + timezone）在 M4 接入：
/// - 启动即请求权限并按「未来 3 期 × 5 条」重排提醒
/// - 通知点击 payload = '/bills/:id'，深链账单详情
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/notification_service.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/billing_repository.dart';
import 'data/reminder_repository.dart';
import 'providers/providers.dart';

void main() {
  final container = ProviderContainer();
  runApp(UncontrolledProviderScope(container: container, child: const RentBookApp()));
  // 首帧后初始化通知（需要 Binding，放 runApp 之后异步执行）
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _bootstrapReminders(container);
  });
}

/// M4 提醒引导流程：初始化服务 → 重排提醒（幂等）。
///
/// 关键：复用 [appDatabaseProvider] 的单例，避免再 new 一个 AppDatabase
/// 造成同文件双连接（drift 会警告 race condition，真机上曾引发首页暂态白屏）。
/// 权限被拒时静默失败（首页/我的页有权限引导入口）。
Future<void> _bootstrapReminders(ProviderContainer container) async {
  try {
    final granted = await NotificationService.instance.init();
    if (!granted) return;
    final db = container.read(appDatabaseProvider);
    final billing = BillingRepository(db);
    final reminder = ReminderRepository(db);
    // 确保未来账期已生成（预生成窗口 35 天），再按未支付账单重排通知
    final contracts = await db.watchContracts().first;
    for (final c in contracts) {
      final id = c.id;
      if (id == null) continue;
      await billing.ensurePeriods(id);
    }
    final plan = await reminder.buildPlan();
    await NotificationService.instance.cancelAll();
    await NotificationService.instance.scheduleAll(plan);
  } catch (_) {
    // 通知失败不影响主流程（离线可用原则）
  }
}

/// 应用根 Widget
class RentBookApp extends ConsumerWidget {
  const RentBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 复用 Provider 缓存的 router：主题切换/任何 rebuild 不再重建导航栈。
    final router = ref.watch(appRouterProvider);
    // 通知点击深链：'/bills/:id' → router 解析跳转
    NotificationService.onTapHandler = (payload) {
      router.go(payload);
    };
    // M10：themeMode 持久化（SharedPreferences key: theme_mode，
    // system/light/dark；默认跟随系统）
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'RentBook',
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
