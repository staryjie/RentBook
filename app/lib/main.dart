/// RentBook —— 租客自用的房租水电记录与分析 App
///
/// 入口：Riverpod Scope + go_router + 品牌主题（DESIGN.md §8 方案A清爽账本蓝）。
/// 通知初始化（flutter_local_notifications + timezone）在 M3 接入。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';

void main() {
  runApp(const ProviderScope(child: RentBookApp()));
}

/// 应用根 Widget
class RentBookApp extends ConsumerWidget {
  const RentBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = buildRouter();
    return MaterialApp.router(
      title: 'RentBook',
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
