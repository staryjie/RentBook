/// 语义化色板 —— M10 深色模式改造的唯一事实来源
///
/// 之前各页面散落 137 处硬编码 `Color(0xFF...)`，深色模式下全部失效
/// （灰底白卡是亮色专属）。本类按「亮/暗各一份枚举值」提供语义色，
/// 页面通过 `AppPalette.of(context)` 取色，禁止再写死十六进制。
///
/// 口径沿用 iOS 惯例：
/// * 亮色 = iOS 浅色（#F2F2F7 底 / 白卡 / #1C1C1E 主文字）
/// * 暗色 = iOS 深色（纯黑底 / #1C1C1E 卡 / 白色主文字）
library;

import 'package:flutter/material.dart';

/// 语义色枚举：页面需要的每一类颜色一个槽位
enum PaletteSlot {
  /// 页面底色（亮 #F2F2F7 / 暗 #000000）
  scaffold,

  /// 卡片底色（亮 white / 暗 #1C1C1E）
  card,

  /// 分组次级底（亮 #F2F2F7 / 暗 #2C2C2E）
  subgroup,

  /// 主文字（亮 #1C1C1E / 暗 white）
  textPrimary,

  /// 次级文字（亮 #8E8E93 / 暗 #98989F）
  textSecondary,

  /// 辅助说明文字（亮 #666F7D / 暗 #A5A9B3）
  textTertiary,

  /// 分隔线/描边（亮 #E5E5EA / 暗 #38383A）
  border,

  /// 未选中 chip/分段控件底（亮 #F2F2F7 / 暗 #2C2C2E）
  chipBg,

  /// 未选中 chip 文字（亮 #3C3C43 / 暗 #D1D1D6）
  chipText,

  /// 输入框浅底（亮 #F2F6FF / 暗 #1C2A48）
  inputTint,

  /// 徽章浅底-绿（已交）（亮 #E8F7EE / 暗 #17301F）
  badgeGreenBg,

  /// 徽章浅底-橙（待交）（亮 #FFF4E5 / 暗 #38280E）
  badgeOrangeBg,

  /// 徽章浅底-红（逾期）（亮 #FFEAEA / 暗 #3A1717）
  badgeRedBg,

  /// 徽章浅底-灰（未开始）（亮 #F2F2F7 / 暗 #2C2C2E）
  badgeGreyBg,
}

/// 亮/暗两套色值
const Map<PaletteSlot, Color> _light = {
  PaletteSlot.scaffold: Color(0xFFF2F2F7),
  PaletteSlot.card: Colors.white,
  PaletteSlot.subgroup: Color(0xFFF2F2F7),
  PaletteSlot.textPrimary: Color(0xFF1C1C1E),
  PaletteSlot.textSecondary: Color(0xFF8E8E93),
  PaletteSlot.textTertiary: Color(0xFF666F7D),
  PaletteSlot.border: Color(0xFFE5E5EA),
  PaletteSlot.chipBg: Color(0xFFF2F2F7),
  PaletteSlot.chipText: Color(0xFF3C3C43),
  PaletteSlot.inputTint: Color(0xFFF2F6FF),
  PaletteSlot.badgeGreenBg: Color(0xFFE8F7EE),
  PaletteSlot.badgeOrangeBg: Color(0xFFFFF4E5),
  PaletteSlot.badgeRedBg: Color(0xFFFFEAEA),
  PaletteSlot.badgeGreyBg: Color(0xFFF2F2F7),
};

const Map<PaletteSlot, Color> _dark = {
  PaletteSlot.scaffold: Colors.black,
  PaletteSlot.card: Color(0xFF1C1C1E),
  PaletteSlot.subgroup: Color(0xFF2C2C2E),
  PaletteSlot.textPrimary: Colors.white,
  PaletteSlot.textSecondary: Color(0xFF98989F),
  PaletteSlot.textTertiary: Color(0xFFA5A9B3),
  PaletteSlot.border: Color(0xFF38383A),
  PaletteSlot.chipBg: Color(0xFF2C2C2E),
  PaletteSlot.chipText: Color(0xFFD1D1D6),
  PaletteSlot.inputTint: Color(0xFF1C2A48),
  PaletteSlot.badgeGreenBg: Color(0xFF17301F),
  PaletteSlot.badgeOrangeBg: Color(0xFF38280E),
  PaletteSlot.badgeRedBg: Color(0xFF3A1717),
  PaletteSlot.badgeGreyBg: Color(0xFF2C2C2E),
};

/// 取色入口：`AppPalette.of(context, PaletteSlot.card)`
Color appPalette(BuildContext context, PaletteSlot slot) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark ? _dark[slot]! : _light[slot]!;
}

/// 语义色（水/电/固定项/状态色）在深色下仍用同色——iOS 惯例是语义色
/// 亮暗通用，只换底衬。需要底衬时用 [appPalette] 的 badge* 槽位。
