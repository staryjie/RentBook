import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/domain/billing_engine.dart';

void main() {
  DateTime d(String s) {
    final p = s.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  group('isAbnormalUsage（F43：异常提示三口径）', () {
    test('无历史也能兜底：4000→40000 用量 36000 命中绝对阈值', () {
      expect(isAbnormalUsage(36000, null, null, 2000), isTrue,
          reason: '上次反馈 40000 没提示——无历史时必须靠绝对阈值兜底');
    });
    test('上期用量×1.15', () {
      // absolute 设很大以排除绝对阈值干扰，只验证 last×1.15 这一条口径
      expect(isAbnormalUsage(5000, null, 4000, 100000), isTrue,
          reason: '5000 > 上期4000×1.15=4600，应命中');
      expect(isAbnormalUsage(4200, null, 4000, 100000), isFalse,
          reason: '4200 < 4600 且未超绝对阈值，不应提示');
    });
    test('近3期均值×1.5', () {
      expect(isAbnormalUsage(9000, 5000, null, 2000), isTrue);
    });
    test('无用量不提示；低于阈值不提示', () {
      expect(isAbnormalUsage(null, 5000, 4000, 2000), isFalse);
      expect(isAbnormalUsage(100, 5000, null, 2000), isFalse);
    });
  });

  group('billableUsage（F39：读数回退从 0 起算）', () {
    test('常规：读数 >= 基线 → 差值', () {
      expect(billableUsage(28, 18), 10);
    });
    test('回退：上一期 28、本期 8 → 记 8 m³，不是 -20', () {
      expect(billableUsage(8, 28), 8);
    });
    test('换表底数 0：读数 12.6 → 12.6', () {
      expect(billableUsage(12.6, 0), closeTo(12.6, 1e-9));
    });
  });

  group('addMonthsSameDay', () {
    test('普通月份 +1', () {
      expect(addMonthsSameDay(d('2026-01-15'), 1), d('2026-02-15'));
    });
    test('目标月天数不足收敛到月末（1-31 → 2-28）', () {
      expect(addMonthsSameDay(d('2026-01-31'), 1), d('2026-02-28'));
    });
    test('跨年（12-15 +1 → 1-15）', () {
      expect(addMonthsSameDay(d('2026-12-15'), 1), d('2027-01-15'));
    });
    test('月末（31）交租：2 月首期取 2-28，下一期回到 3-31（F-07）', () {
      final monthly = buildPeriods(
        startDate: d('2026-01-31'),
        endDate: d('2026-12-31'),
        paymentDay: 31,
        today: d('2026-04-01'),
        lookAheadDays: 0,
      );
      expect(monthly[0].dueDate, d('2026-01-31'));
      expect(monthly[1].dueDate, d('2026-02-28'));
      expect(monthly[2].dueDate, d('2026-03-31'));
    });
  });

  group('buildPeriods（合同 2026-11-14 起，交租日 15）', () {
    final periods = buildPeriods(
      startDate: d('2026-11-14'),
      endDate: d('2027-11-14'),
      paymentDay: 15,
      today: d('2026-12-06'),
      lookAheadDays: 0, // 只生成到今天的账期
    );

    test('首期从合同开始日开始，首个交租日为当月 15 号', () {
      expect(periods.first.periodStart, d('2026-11-14'));
      expect(periods.first.dueDate, d('2026-11-15'));
    });

    test('第二期 = 首交租日+1天 00:00，交租日次月 15 号', () {
      final second = periods[1];
      expect(second.periodStart, DateTime(2026, 11, 16));
      expect(second.dueDate, d('2026-12-15'));
    });

    test('账期连续：上一期结束日+1 = 下一期开始日', () {
      for (var i = 1; i < periods.length; i++) {
        expect(
          periods[i].periodStart,
          DateTime(
            periods[i - 1].periodEnd.year,
            periods[i - 1].periodEnd.month,
            periods[i - 1].periodEnd.day,
          ).add(const Duration(days: 1)),
        );
      }
    });

    test('预生成窗口：today=12-06 + 0 天 lookahead 只出到 12-15 账期', () {
      expect(periods.last.dueDate, d('2026-12-15'));
    });
  });

  group('buildPeriods（交租日 20 晚于开始日 11-05，首交租日顺延下月）', () {
    final periods = buildPeriods(
      startDate: d('2026-11-05'),
      endDate: d('2027-11-05'),
      paymentDay: 20,
      today: d('2026-11-06'),
    );
    test('首交租日 = 11-20（当月未过）', () {
      // 11-05 开始，当月 20 号未过 → 首期 11-05 ~ 11-20
      expect(periods.first.dueDate, d('2026-11-20'));
    });
  });

  group('buildPeriods（交租日 5 早于开始日 11-20）', () {
    final periods = buildPeriods(
      startDate: d('2026-11-20'),
      endDate: d('2027-11-20'),
      paymentDay: 5,
      today: d('2026-12-06'),
    );
    test('首交租日顺延到 12-05', () {
      expect(periods.first.dueDate, d('2026-12-05'));
      expect(periods.first.periodStart, d('2026-11-20'));
    });
  });

  group('matchPrice（调价不回溯）', () {
    test('取 effectiveFrom <= periodStart 的最近一条', () {
      final price = matchPrice(
        history: [
          PriceSnapshot(rentCents: 260000, waterUnitPrice: 5.5, elecUnitPrice: 1.2, effectiveFrom: d('2026-11-14')),
          PriceSnapshot(rentCents: 280000, waterUnitPrice: 6.0, elecUnitPrice: 1.3, effectiveFrom: d('2027-01-01')),
        ],
        periodStart: d('2026-12-16'),
        fallback: PeriodPrice(rentCents: 999, waterUnitPrice: 0, elecUnitPrice: 0),
      );
      expect(price.rentCents, 260000);
      expect(price.waterUnitPrice, 5.5);
    });

    test('调价后新账期用新价', () {
      final price = matchPrice(
        history: [
          PriceSnapshot(rentCents: 260000, waterUnitPrice: 5.5, elecUnitPrice: 1.2, effectiveFrom: d('2026-11-14')),
          PriceSnapshot(rentCents: 280000, waterUnitPrice: 6.0, elecUnitPrice: 1.3, effectiveFrom: d('2027-01-01')),
        ],
        periodStart: d('2027-01-16'),
        fallback: PeriodPrice(rentCents: 999, waterUnitPrice: 0, elecUnitPrice: 0),
      );
      expect(price.rentCents, 280000);
    });

    test('无历史记录用 fallback', () {
      final price = matchPrice(
        history: [],
        periodStart: d('2026-12-16'),
        fallback: PeriodPrice(rentCents: 123, waterUnitPrice: 4.5, elecUnitPrice: 0.9),
      );
      expect(price.rentCents, 123);
    });
  });

  group('prorateRentCents（非整月折算，分母固定 30）', () {
    test('整月不折算', () {
      expect(prorateRentCents(monthlyRentCents: 260000, days: 31), 260000);
    });
    test('11-14 ~ 11-15 = 2 天 → 2600 × 2 / 30 = 173', () {
      expect(prorateRentCents(monthlyRentCents: 260000, days: 2), 17333);
    });
    test('边界：恰好 30 天不折算', () {
      expect(prorateRentCents(monthlyRentCents: 260000, days: 30), 260000);
    });
  });

  group('estimateUnbilled（未计费预估）', () {
    test('无历史：水电为 null', () {
      final r = estimateUnbilled(monthlyRentCents: 260000, activeFixedCents: 3000, recentBills: []);
      expect(r.waterCents, isNull);
      expect(r.elecCents, isNull);
      expect(r.totalCents, 263000);
    });
    test('近 3 期均值（超过 3 条只取最后 3 条）', () {
      final r = estimateUnbilled(
        monthlyRentCents: 260000,
        activeFixedCents: 3000,
        recentBills: [
          UtilityPair(waterCents: 1000, elecCents: 2000),
          UtilityPair(waterCents: 2000, elecCents: 3000),
          UtilityPair(waterCents: 3000, elecCents: 4000),
          UtilityPair(waterCents: 3000, elecCents: 3000), // 只取后 3 条
        ],
      );
      expect(r.waterCents, ((2000 + 3000 + 3000) / 3).round());
      expect(r.elecCents, ((3000 + 4000 + 3000) / 3).round());
    });
  });
}
