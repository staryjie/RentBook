// 单测 —— Contract 领域逻辑（交租日推算/剩余租期）
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/domain/contract.dart';

Contract _c(DateTime end, {int paymentDay = 15}) => Contract(
      id: 1,
      title: '测试公寓',
      address: '',
      monthlyRentCents: 260000,
      startDate: DateTime(2025, 11, 15),
      endDate: end,
      paymentDay: paymentDay,
      depositCents: 520000,
      status: ContractStatus.active,
    );

void main() {
  group('nextPaymentDate（账期=交租日滚动，FEATURES.md 规则1）', () {
    test('交租日未到 → 本月交租日', () {
      final (date, days) = _c(DateTime(2026, 12, 31), paymentDay: 15)
          .nextPaymentDate(DateTime(2026, 12, 5));
      expect(date, DateTime(2026, 12, 15));
      expect(days, 10); // 与原型演示「还有 10 天」一致
    });

    test('交租日已过 → 下月交租日', () {
      final (date, days) = _c(DateTime(2026, 12, 31), paymentDay: 15)
          .nextPaymentDate(DateTime(2026, 12, 16));
      expect(date, DateTime(2027, 1, 15));
      expect(days, 30);
    });

    test('当天交租 → 今天', () {
      final (date, days) = _c(DateTime(2026, 12, 31), paymentDay: 15)
          .nextPaymentDate(DateTime(2026, 12, 15));
      expect(date, DateTime(2026, 12, 15));
      expect(days, 0);
    });
  });

  group('daysUntilEnd', () {
    test('剩余租期', () {
      expect(
        _c(DateTime(2026, 12, 15)).daysUntilEnd(DateTime(2026, 12, 5)),
        10,
      );
    });

    test('已过期返回负数', () {
      expect(
        _c(DateTime(2026, 12, 1)).daysUntilEnd(DateTime(2026, 12, 5)),
        -4,
      );
    });
  });
}
