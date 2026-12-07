/// 交租日生效日规则单测（domain/payment_day.dart）
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/domain/payment_day.dart';

void main() {
  group('nextEffectiveDate', () {
    final now = DateTime(2026, 12, 7, 9, 30, 45);

    test('无账期 → 明天 00:00（不是 now+24h 的带时分秒时刻）', () {
      expect(nextEffectiveDate(null, now: now), DateTime(2026, 12, 8));
    });

    test('有账期 → 期末次日 00:00，期末 23:59:59 不残留', () {
      final periodEnd = DateTime(2026, 12, 15, 23, 59, 59);
      expect(nextEffectiveDate(periodEnd, now: now), DateTime(2026, 12, 16));
    });

    test('跨月/跨年边界正确', () {
      expect(
          nextEffectiveDate(DateTime(2026, 12, 31, 23, 59, 59), now: now),
          DateTime(2027, 1, 1));
      expect(nextEffectiveDate(null, now: DateTime(2026, 2, 28, 20)),
          DateTime(2026, 3, 1));
    });

    test('不修改传入的 DateTime', () {
      final end = DateTime(2026, 12, 15, 23, 59, 59);
      nextEffectiveDate(end, now: now);
      expect(end, DateTime(2026, 12, 15, 23, 59, 59));
    });
  });
}
