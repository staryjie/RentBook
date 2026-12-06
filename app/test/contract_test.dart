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

    test('月末（31）在 2 月自动取当月最后一天（F-07）', () {
      final (date, days) = _c(DateTime(2026, 12, 31), paymentDay: 31)
          .nextPaymentDate(DateTime(2026, 2, 10));
      expect(date, DateTime(2026, 2, 28));
      expect(days, 18);
    });

    test('月末（31）跨年边界：12-31 当天即交租日；次日顺延到次年 1-31', () {
      final (sameDay, _) = _c(DateTime(2027, 12, 31), paymentDay: 31)
          .nextPaymentDate(DateTime(2026, 12, 31));
      expect(sameDay, DateTime(2026, 12, 31));
      final (next, _) = _c(DateTime(2027, 12, 31), paymentDay: 31)
          .nextPaymentDate(DateTime(2027, 1, 1));
      expect(next, DateTime(2027, 1, 31));
    });
  });

  group('交租日候选（F-07）', () {
    test('覆盖 1~28 任意天数与月末 31，不含 29/30', () {
      expect(paymentDayOptions.first, 1);
      expect(paymentDayOptions.last, 31);
      expect(paymentDayOptions, contains(28));
      expect(paymentDayOptions, isNot(contains(29)));
      expect(paymentDayOptions, isNot(contains(30)));
      expect(paymentDayOptions.length, 29);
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
