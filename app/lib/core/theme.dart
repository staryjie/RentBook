/// 应用主题 —— RentBook 品牌规范（DESIGN.md §8，2026-12-06 定案）
///
/// 主色方案 A「清爽账本蓝」：primary #2F6FE8 / light #3E8BFF / dark #2456C4，
/// 金币点缀色 #FFC53D 仅用于金额强调，不作为可交互色。
/// 语义色沿用 iOS 默认（水 #00C7BE / 电 #FF9500 / 固定项 #AF52DE）。
library;

import 'package:flutter/material.dart';

/// 品牌色板（与图标渐变同源，唯一事实来源在 DESIGN.md §8）
abstract final class RentBookColors {
  /// 主色：可靠账本蓝
  static const Color primary = Color(0xFF2F6FE8);

  /// 渐变起点 / 浅色强调
  static const Color primaryLight = Color(0xFF3E8BFF);

  /// 渐变终点 / 按压态
  static const Color primaryDark = Color(0xFF2456C4);

  /// 金币强调色（金额/图标点缀，不可交互）
  static const Color accent = Color(0xFFFFC53D);

  /// 蓝调浅背景（预览条/浅色卡片）
  static const Color surfaceTint = Color(0xFFF2F6FF);

  /// 水费语义色
  static const Color water = Color(0xFF00C7BE);

  /// 电费语义色
  static const Color elec = Color(0xFFFF9500);

  /// 固定费用项语义色
  static const Color fixed = Color(0xFFAF52DE);

  /// 语义绿（已交/成功）
  static const Color green = Color(0xFF34C759);
}

/// 构建亮色主题；与原型 CSS 变量保持同源。
ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: RentBookColors.primary);
  return _base(scheme).copyWith(
    scaffoldBackgroundColor: const Color(0xFFF2F2F7),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFF2F2F7),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: RentBookColors.primary),
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1C1C1E),
      ),
    ),
    navigationBarTheme: _navBar(scheme),
  );
}

/// 深色主题：同 seed 生成，表面色交给 Material 3 自动配平。
ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: RentBookColors.primary,
    brightness: Brightness.dark,
  );
  return _base(scheme).copyWith(
    scaffoldBackgroundColor: Colors.black,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.black,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
    ),
    navigationBarTheme: _navBar(scheme),
  );
}

ThemeData _base(ColorScheme scheme) {
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final dark = scheme.brightness == Brightness.dark;
  return base.copyWith(
    cardTheme: CardTheme(
      color: dark ? const Color(0xFF1C1C1E) : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: RentBookColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: RentBookColors.primary,
        side: BorderSide(color: RentBookColors.primary.withOpacity(0.3)),
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF545458) : const Color(0x1F3C3C43),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF545458) : const Color(0x1F3C3C43),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      side: BorderSide.none,
      backgroundColor: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
    ),
  );
}

NavigationBarThemeData _navBar(ColorScheme scheme) {
  final dark = scheme.brightness == Brightness.dark;
  return NavigationBarThemeData(
    backgroundColor: dark ? const Color(0xFF1C1C1E) : Colors.white,
    indicatorColor: RentBookColors.primary.withOpacity(0.12),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const IconThemeData(color: RentBookColors.primary)
          : const IconThemeData(color: Color(0xFF8E8E93)),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontSize: 10,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w600
            : FontWeight.w400,
        color: states.contains(WidgetState.selected)
            ? RentBookColors.primary
            : const Color(0xFF8E8E93),
      ),
    ),
  );
}
