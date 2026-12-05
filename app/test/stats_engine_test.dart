import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/domain/stats_engine.dart';

void main() {
  group('monthlyAggregate（按月聚合账单）', () {
    test('空列表返回空', () {
      final r = monthlyAggregate([], months: 6, today: DateTime(2026, 12, 6));
      expect(r, isEmpty);
    });

    test('6 个月窗口外的账单被排除', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2026, 7, 15), rent: 260000, water: 5940, elec: 14700),
        _bill(2, DateTime(2026, 1, 10), rent: 260000),
      ], months: 6, today: DateTime(2026, 12, 6));
      expect(r.length, 1);
      expect(r.first.label, '2026-07');
      expect(r.first.rentCents, 260000);
    });

    test('同月多张账单合并（如衔接合同）', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2026, 11, 14), rent: 17333, water: 5940, elec: 14700),
        _bill(2, DateTime(2026, 11, 20), rent: 260000),
      ], months: 6, today: DateTime(2026, 12, 6));
      expect(r.length, 1);
      expect(r.first.label, '2026-11');
      expect(r.first.rentCents, 277333);
      expect(r.first.waterCents, 5940);
    });

    test('跨合同聚合（多合同账单混排）', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2026, 12, 1), rent: 260000, c: 1),
        _bill(2, DateTime(2026, 12, 1), rent: 150000, c: 2),
      ], months: 6, today: DateTime(2026, 12, 6));
      expect(r.first.rentCents, 410000);
    });

    test('dueDate 为聚合锚点（yM 分组），跨月不合并', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2026, 10, 31), rent: 100000),
        _bill(2, DateTime(2026, 11, 1), rent: 100000),
      ], months: 6, today: DateTime(2026, 12, 6));
      expect(r.length, 2);
      expect(r.map((e) => e.label).toList(), ['2026-10', '2026-11']);
    });

    test('窗口起点对齐自然月（12-06 往前 6 个月 → 2026-07 起）', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2026, 6, 30), rent: 100000),
        _bill(2, DateTime(2026, 7, 1), rent: 200000),
      ], months: 6, today: DateTime(2026, 12, 6));
      expect(r.length, 1);
      expect(r.first.label, '2026-07');
    });
  });

  group('statsSummary（统计卡）', () {
    test('已交合计与期数', () {
      final s = statsSummary([
        _bill(1, DateTime(2026, 10, 15), rent: 260000, paid: true),
        _bill(2, DateTime(2026, 11, 15), rent: 260000, paid: true),
        _bill(3, DateTime(2026, 12, 15), rent: 260000, paid: false),
      ]);
      expect(s.paidTotalCents, 520000);
      expect(s.paidCount, 2);
      expect(s.unpaidCount, 1);
    });

    test('无数据安全', () {
      final s = statsSummary([]);
      expect(s.paidTotalCents, 0);
      expect(s.paidCount, 0);
      expect(s.unpaidCount, 0);
    });
  });

  group('utilityTrend（水电趋势，抄表事件聚合）', () {
    test('从抄表事件还原月度用量与金额', () {
      final r = utilityTrend([
        _meter(DateTime(2026, 10, 14), kind: 'water', prev: 1075.6, cur: 1086.4, price: 5.5),
        _meter(DateTime(2026, 11, 14), kind: 'water', prev: 1086.4, cur: 1098.0, price: 5.5),
        _meter(DateTime(2026, 11, 14), kind: 'electricity', prev: 4398.8, cur: 4521.3, price: 1.2),
      ]);
      expect(r.length, 2);
      expect(r[0].label, '2026-10');
      expect(r[0].waterUsage, closeTo(10.8, 0.01));
      expect(r[0].waterCents, closeTo(10.8 * 5.5 * 100, 1));
      expect(r[0].elecUsage, isNull);
      expect(r[1].label, '2026-11');
      expect(r[1].waterUsage, closeTo(11.6, 0.01));
      expect(r[1].elecUsage, closeTo(122.5, 0.01));
      expect(r[1].elecCents, closeTo(122.5 * 1.2 * 100, 1));
    });

    test('空事件列表返回空', () {
      expect(utilityTrend([]), isEmpty);
    });
  });
}

/// 构造测试用账单
StatsBill _bill(int id, DateTime due,
    {int rent = 0, int water = 0, int elec = 0, int fixed = 0, bool paid = false, int c = 1}) {
  final total = rent + water + elec + fixed;
  return StatsBill(
    id: id,
    contractId: c,
    dueDate: due,
    rentCents: rent,
    waterCents: water,
    elecCents: elec,
    fixedCents: fixed,
    totalCents: total,
    paid: paid,
  );
}

/// 构造测试用抄表事件
StatsMeter _meter(DateTime date, {required String kind, required double prev, required double cur, required double price}) =>
    StatsMeter(readingDate: date, kind: kind, usage: cur - prev, unitPrice: price);
