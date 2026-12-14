import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/domain/stats_engine.dart';

void main() {
  group('billsOfMonth（点柱选账单筛选）', () {
    test('按 dueDate 自然月筛选，忽略年份不同的同月', () {
      final bills = [
        _bill(1, DateTime(2026, 11, 14)),
        _bill(2, DateTime(2026, 11, 20)),
        _bill(3, DateTime(2026, 12, 15)),
        _bill(4, DateTime(2025, 11, 15)),
      ];
      final r = billsOfMonth(bills, '2026-11');
      expect(r.map((e) => e.id), [1, 2]);
    });

    test('无匹配月份返回空', () {
      expect(billsOfMonth([_bill(1, DateTime(2026, 1, 15))], '2026-11'), isEmpty);
    });
  });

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

    test('P2：months<=0 为全部历史，不受 120 期硬编码截断', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2014, 1, 10), rent: 100000),
        _bill(2, DateTime(2026, 12, 1), rent: 200000),
      ], months: 0, today: DateTime(2026, 12, 6));
      expect(r.map((e) => e.label).toList(), ['2014-01', '2026-12']);
    });

    test('P2：未来月份账单（2099）不计入当前统计', () {
      final r = monthlyAggregate([
        _bill(1, DateTime(2026, 11, 10), rent: 100000),
        _bill(2, DateTime(2099, 1, 10), rent: 999900),
      ], months: 0, today: DateTime(2026, 12, 6));
      expect(r.length, 1);
      expect(r.first.label, '2026-11');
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

    test('导入场景：07/08/09 月抄表按自然月聚合，不重复月份键', () {
      // 真机回归（M8）：X 轴出现重复月份标签——readingDate 用月末自然日，
      // 聚合键必须是「自然月」而不是同一 key 出现两次（水/电同月事件合并）
      final r = utilityTrend([
        _meter(DateTime(2026, 7, 31), kind: 'water', prev: 0, cur: 1075.6, price: 5.5),
        _meter(DateTime(2026, 7, 31), kind: 'electricity', prev: 0, cur: 4398.8, price: 1.2),
        _meter(DateTime(2026, 8, 31), kind: 'water', prev: 1075.6, cur: 1086.4, price: 5.5),
        _meter(DateTime(2026, 8, 31), kind: 'electricity', prev: 4398.8, cur: 4521.3, price: 1.2),
        _meter(DateTime(2026, 9, 30), kind: 'water', prev: 1086.4, cur: 1097.2, price: 5.5),
        _meter(DateTime(2026, 9, 30), kind: 'electricity', prev: 4521.3, cur: 4650.5, price: 1.2),
      ]);
      expect(r.map((p) => p.label).toList(), ['2026-07', '2026-08', '2026-09']);
      // 首期无基线（prev=0）→ usage null，07 月不画点、不计金额（不虚增）
      expect(r[0].waterUsage, isNull);
      expect(r[0].waterCents, isNull);
      expect(r[1].waterUsage, closeTo(10.8, 0.01));
      expect(r[1].waterCents, closeTo(10.8 * 5.5 * 100, 1));
      expect(r[2].elecUsage, closeTo(129.2, 0.01));
    });
  });

  group('detectAnomalies（F-34 异常用量检测）', () {
    test('第 2 期即检测：用量 > 前 1 期均值 ×1.5 时标记（原从第 4 期起，审计 #3 修复）', () {
      final r = detectAnomalies([
        _meter(DateTime(2026, 1, 15), kind: 'water', prev: 100, cur: 110, price: 5.5),
        _meter(DateTime(2026, 2, 15), kind: 'water', prev: 110, cur: 150, price: 5.5),
      ]);
      // 上期用量 10，本期 40 > 10×1.5 → 标记
      expect(r.length, 1);
      expect(r.first.label, '2026-02');
      expect(r.first.usage, closeTo(40, 0.01));
      expect(r.first.baselineAvg, closeTo(10, 0.01));
      expect(r.first.ratio, closeTo(4, 0.01));
    });

    test('未超阈值不标记；跨合同分组互不干扰', () {
      final events = <StatsMeter>[];
      for (final c in [1, 2]) {
        for (var m = 1; m <= 3; m++) {
          events.add(_meter(DateTime(2026, m, 15), kind: 'electricity',
              prev: 100.0 + (m - 1) * 100, cur: 100.0 + m * 100, price: 1.2, c: c));
        }
        // 合同 1 正常 100；合同 2 突增 200（> 100×1.5）
        events.add(_meter(DateTime(2026, 4, 15), kind: 'electricity',
            prev: 400, cur: c == 1 ? 500 : 600, price: 1.2, c: c));
      }
      final r = detectAnomalies(events);
      expect(r.length, 1);
      expect(r.first.contractId, 2);
      expect(r.first.label, '2026-04');
    });

    test('不足 2 期或无基线事件不标记', () {
      expect(detectAnomalies([
        _meter(DateTime(2026, 1, 15), kind: 'water', prev: 0, cur: 100, price: 5.5),
        _meter(DateTime(2026, 2, 15), kind: 'water', prev: 100, cur: 140, price: 5.5),
      ]), isEmpty);
    });

    test('绝对阈值兜底：电用量 2100 kWh > 2000 即使未超均值 1.5 倍也标记（F-34 原需求）', () {
      final r = detectAnomalies([
        _meter(DateTime(2026, 1, 15), kind: 'electricity', prev: 100, cur: 3100, price: 1.2),
        _meter(DateTime(2026, 2, 15), kind: 'electricity', prev: 3100, cur: 6200, price: 1.2),
      ]);
      // 两期用量均 3000，均值 3000，6.2k 未超 1.5×，但绝对阈值 2000 兜底 → 标记
      expect(r.length, 1);
      expect(r.first.kind, 'electricity');
      expect(r.first.usage, closeTo(3100, 0.01));
    });

    test('上期 ×1.15 口径：电用量 1300 > 上期 1000×1.15 且未超均值 1.5 倍也标记', () {
      final r = detectAnomalies([
        _meter(DateTime(2026, 1, 15), kind: 'electricity', prev: 10000, cur: 11000, price: 1.2),
        _meter(DateTime(2026, 2, 15), kind: 'electricity', prev: 11000, cur: 12000, price: 1.2),
        _meter(DateTime(2026, 3, 15), kind: 'electricity', prev: 12000, cur: 13300, price: 1.2),
      ]);
      // 前两期用量 1000/1000 均值 1000，本期 1300 ≤ 1500（未超 1.5×），
      // 但 1300 > 上期 1000×1.15=1150 → 标记
      expect(r.length, 1);
      expect(r.first.label, '2026-03');
      expect(r.first.ratio, closeTo(1.3, 0.01));
    });
  });

  group('quarterlyTrend（F-31 季度聚合）', () {
    test('月度点按季度求和，标签为 yyyy-Qn', () {
      final r = quarterlyTrend([
        const UtilityPoint(
            label: '2026-01', waterUsage: 10, waterCents: 55,
            elecUsage: 100, elecCents: 120),
        const UtilityPoint(
            label: '2026-02', waterUsage: 11, waterCents: 60.5,
            elecUsage: 110, elecCents: 132),
        const UtilityPoint(
            label: '2026-04', waterUsage: 12, waterCents: 66,
            elecUsage: 120, elecCents: 144),
      ]);
      expect(r.map((e) => e.label).toList(), ['2026-Q1', '2026-Q2']);
      expect(r[0].waterUsage, closeTo(21, 0.01));
      expect(r[0].elecCents, closeTo(252, 0.01));
      expect(r[1].waterUsage, closeTo(12, 0.01));
    });

    test('整季度无数据时保留 null，不虚增 0', () {
      final r = quarterlyTrend([
        const UtilityPoint(
            label: '2026-01', waterUsage: null, waterCents: null,
            elecUsage: null, elecCents: null),
      ]);
      expect(r.single.waterUsage, isNull);
      expect(r.single.elecCents, isNull);
    });
  });

  group('limitTrendPoints（F-30 时间窗裁剪）', () {
    final points = [
      const UtilityPoint(label: '2026-06', waterUsage: 1, waterCents: 1,
          elecUsage: 1, elecCents: 1),
      const UtilityPoint(label: '2026-11', waterUsage: 2, waterCents: 2,
          elecUsage: 2, elecCents: 2),
      const UtilityPoint(label: '2026-12', waterUsage: 3, waterCents: 3,
          elecUsage: 3, elecCents: 3),
    ];
    test('months <= 0 返回全部', () {
      expect(limitTrendPoints(points, months: 0, today: DateTime(2026, 12, 6)),
          points);
    });

    test('按自然月裁剪窗口外点', () {
      final r = limitTrendPoints(points,
          months: 2, today: DateTime(2026, 12, 6));
      expect(r.map((e) => e.label).toList(), ['2026-11', '2026-12']);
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
StatsMeter _meter(DateTime date,
        {required String kind, required double prev, required double cur,
        required double price, int c = 1}) =>
    StatsMeter(
      readingDate: date,
      kind: kind,
      // prev=0 视作无基线（首期）：与 StatsRepository._usageOf 口径一致
      usage: prev == 0 ? null : cur - prev,
      unitPrice: price,
      contractId: c,
    );
