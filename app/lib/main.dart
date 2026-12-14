/// RentBook —— 租客自用的房租水电记录与分析 App
///
/// 入口：Riverpod Scope + go_router + 品牌主题（DESIGN.md §8 方案A清爽账本蓝）。
/// 通知初始化（flutter_local_notifications + timezone）在 M4 接入：
/// - 启动即请求权限并按「每账单最多 10 条、全局 60 条上限」重排提醒
/// - 通知点击 payload = '/bills/:id'，深链账单详情
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/notification_service.dart';
import 'core/router.dart';
import 'core/theme.dart';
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

    // 冷启动深链：点通知打开 App 时，onDidReceiveNotificationResponse 不会触发，
    // 必须显式查 launch details 再 go 到目标账单（否则只到首页）。
    final launchPayload = await NotificationService.instance.consumeLaunchPayload();
    if (launchPayload != null && launchPayload.startsWith('/bills/')) {
      container.read(appRouterProvider).go(launchPayload);
    }

    // 复用注入了 SettingsRepository 的 provider（而非 new 一个裸 ReminderRepository），
    // 否则总开关/通知时间/提前档位在冷启动时全部被忽略，按默认排满。
    final reminder = container.read(reminderRepositoryProvider);
    await rescheduleReminders(
      db: container.read(appDatabaseProvider),
      billing: container.read(billingRepositoryProvider),
      reminder: reminder,
      granted: granted,
    );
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
