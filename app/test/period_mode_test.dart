/// 账期两种口径单元测试：anniversary 起租日推算 / calendar 自然月折算
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/domain/billing_engine.dart';
import 'package:rentbook/domain/period_mode.dart';

void main() {
  final today = DateTime(2026, 3, 1);

  DateTime d(int y, int m, int day) => DateTime(y, m, day);

  List<PeriodRange> build(
    DateTime start,
    DateTime end,
    PeriodMode mode, {
    int paymentDay = 15,
  }) =>
      buildPeriods(
        startDate: start,
        endDate: end,
        paymentDay: paymentDay,
        today: today,
        lookAheadDays: 400,
        periodMode: mode,
      );

  group('anniversary 起租日推算', () {
    test('3.18 起租 → 3.18–4.17（4.17 交租）、4.18–5.17；paymentDay 不参与', () {
      final p = build(
        d(2026, 3, 18),
        d(2027, 3, 18),
        PeriodMode.anniversary,
        paymentDay: 5,
      );
      expect(p[0].periodStart, d(2026, 3, 18));
      expect(p[0].dueDate, d(2026, 4, 17));
      expect(p[0].isPartial, isFalse);
      expect(p[1].periodStart, d(2026, 4, 18));
      expect(p[1].dueDate, d(2026, 5, 17));
      expect(p[1].isPartial, isFalse);
      expect(p[2].periodStart, d(2026, 5, 18));
      expect(p[2].dueDate, d(2026, 6, 17));
    });

    test('月末收敛：1.31 起租 → 首期交租 2.27，第二期交租 3.30', () {
      final p = build(d(2026, 1, 31), d(2026, 5, 31), PeriodMode.anniversary);
      expect(p[0].periodStart, d(2026, 1, 31));
      expect(p[0].dueDate, d(2026, 2, 27));
      expect(p[1].periodStart, d(2026, 2, 28));
      expect(p[1].dueDate, d(2026, 3, 30));
      expect(p[2].periodStart, d(2026, 3, 31));
    });

    test('28 天整月不折算：2.1–2.28 是整月，房租收全额', () {
      final p = build(d(2026, 2, 1), d(2026, 4, 1), PeriodMode.anniversary);
      expect(p.first.days, 28);
      expect(p.first.isPartial, isFalse);
      expect(
        proratePeriodCents(
          monthlyRentCents: 260000,
          days: p.first.days,
          isPartial: p.first.isPartial,
        ),
        260000,
      );
    });

    test('末期被合同结束日截断：3.18–4.10 标 isPartial 并按 24 天折算', () {
      final p = build(d(2026, 3, 18), d(2026, 4, 10), PeriodMode.anniversary);
      expect(p, hasLength(1));
      expect(p.single.periodEnd, DateTime(2026, 4, 10, 23, 59, 59));
      expect(p.single.dueDate, d(2026, 4, 17));
      expect(p.single.isPartial, isTrue);
      expect(p.single.days, 24);
      expect(
        proratePeriodCents(
          monthlyRentCents: 260000,
          days: p.single.days,
          isPartial: p.single.isPartial,
        ),
        208000,
      );
    });
  });

  group('calendar 自然月折算', () {
    test('3.18 起租 → 首期 3.18–3.31 共 14 天按天折算，交租日沿用 paymentDay', () {
      final p = build(
        d(2026, 3, 18),
        d(2026, 6, 30),
        PeriodMode.calendar,
        paymentDay: 15,
      );
      expect(p[0].periodStart, d(2026, 3, 18));
      expect(p[0].periodEnd, DateTime(2026, 3, 31, 23, 59, 59));
      expect(p[0].days, 14);
      expect(p[0].isPartial, isTrue);
      // 3 月账期在下月 15 号交租；整月账期顺延到再下月，避免 dueDate 重复
      expect(p[0].dueDate, d(2026, 4, 15));
      expect(
        proratePeriodCents(
          monthlyRentCents: 260000,
          days: p[0].days,
          isPartial: p[0].isPartial,
        ),
        121333,
      );

      expect(p[1].periodStart, d(2026, 4, 1));
      expect(p[1].periodEnd, DateTime(2026, 4, 30, 23, 59, 59));
      expect(p[1].dueDate, d(2026, 5, 15));
      expect(p[1].dueDate, isNot(p[0].dueDate),
          reason: 'dueDate 重复会让 ensurePeriods 漏掉整月账期');
      expect(p[1].isPartial, isFalse);
      expect(
        proratePeriodCents(
          monthlyRentCents: 260000,
          days: p[1].days,
          isPartial: p[1].isPartial,
        ),
        260000,
      );
    });

    test('末期按合同结束日截断：4.1–4.20 标 isPartial 并按 20 天折算', () {
      final p = build(d(2026, 3, 18), d(2026, 4, 20), PeriodMode.calendar);
      expect(p[1].periodStart, d(2026, 4, 1));
      expect(p[1].periodEnd, DateTime(2026, 4, 20, 23, 59, 59));
      expect(p[1].isPartial, isTrue);
      expect(p[1].days, 20);
      expect(
        proratePeriodCents(
          monthlyRentCents: 260000,
          days: p[1].days,
          isPartial: p[1].isPartial,
        ),
        173333,
      );
    });

    test('月初起租不算部分账期；paymentDay=31 收敛到月末', () {
      final p = build(
        d(2026, 2, 1),
        d(2026, 4, 30),
        PeriodMode.calendar,
        paymentDay: 31,
      );
      expect(p[0].periodStart, d(2026, 2, 1));
      expect(p[0].isPartial, isFalse);
      expect(p[0].dueDate, d(2026, 3, 31));
      expect(p[1].dueDate, d(2026, 4, 30));
    });
  });
}
