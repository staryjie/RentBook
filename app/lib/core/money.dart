/// 金额工具 —— 全库金额以整型「分」存储，UI 层统一格式化（DESIGN.md §4）
library;

/// 分 → 「¥2,600.00」样式字符串（千分位 + 两位小数）
String formatCents(int cents, {String symbol = '¥'}) {
  final yuan = cents ~/ 100;
  final fen = (cents % 100).abs().toString().padLeft(2, '0');
  final yuanStr = yuan.abs().toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]},',
      );
  final sign = cents < 0 ? '-' : '';
  return '$sign$symbol$yuanStr.$fen';
}

/// 元（可带小数）→ 分；解析失败返回 null
int? yuanToCents(String input) {
  final v = double.tryParse(input.trim());
  if (v == null) return null;
  return (v * 100).round();
}

/// 读数允许 1 位小数：×10 存整（DESIGN.md §4 金额精度）
int? readingToDb(String input) {
  final v = double.tryParse(input.trim());
  if (v == null) return null;
  return (v * 10).round();
}

/// 数据库读数（×10 整数）→ 展示字符串（去掉多余的 .0）
String dbReadingToText(int db) {
  final v = db / 10;
  return v == v.roundToDouble() ? v.round().toString() : v.toString();
}
