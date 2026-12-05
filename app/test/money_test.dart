// 单测 —— 金额与读数工具（domain 纯 Dart，遵循全局测试约定）
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/core/money.dart';

void main() {
  group('formatCents', () {
    test('基本格式化：分 → ¥千分位两位小数', () {
      expect(formatCents(260000), '¥2,600.00');
      expect(formatCents(284950), '¥2,849.50');
      expect(formatCents(50), '¥0.50');
      expect(formatCents(0), '¥0.00');
    });

    test('负数：减免/调整', () {
      expect(formatCents(-12350), '-¥123.50');
    });

    test('自定义符号', () {
      expect(formatCents(100, symbol: ''), '1.00');
    });
  });

  group('yuanToCents', () {
    test('元 → 分四舍五入', () {
      expect(yuanToCents('2600'), 260000);
      expect(yuanToCents('5.5'), 550);
      expect(yuanToCents('1.23'), 123);
      expect(yuanToCents('0.1'), 10);
    });

    test('非法输入返回 null', () {
      expect(yuanToCents(''), isNull);
      expect(yuanToCents('abc'), isNull);
      expect(yuanToCents('  '), isNull);
    });
  });

  group('读数 ×10 存整', () {
    test('readingToDb 允许 1 位小数', () {
      expect(readingToDb('1075.6'), 10756);
      expect(readingToDb('1086'), 10860);
      expect(readingToDb('4398.8'), 43988);
      expect(readingToDb('x'), isNull);
    });

    test('dbReadingToText 还原展示', () {
      expect(dbReadingToText(10756), '1075.6');
      expect(dbReadingToText(10860), '1086');
    });
  });
}
