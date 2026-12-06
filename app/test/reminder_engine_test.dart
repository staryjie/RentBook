import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/domain/reminder_engine.dart';

/// 提醒引擎测试：多级提醒计划生成（提前 7/3/1 天 + 当天 + 逾期第 1 天，各 09:00）
void main() {
  group('reminderPlanForBill（每账单 ≤5 条）', () {
    // 账单：dueDate = 2026-12-15，billId = 42
    final due = DateTime(2026, 12, 15);

    test('生成 5 条提醒：-7/-3/-1/当天/+1，各 09:00', () {
      final plan = reminderPlanForBill(billId: 42, dueDate: due, now: DateTime(2026, 11, 1));
      expect(plan.length, 5);
      // id = billId*10 + index（0..4）
      expect(plan.map((p) => p.id).toList(), [420, 421, 422, 423, 424]);
      // 触发时刻全部为 09:00
      for (final p in plan) {
        expect(p.scheduled.hour, 9, reason: '所有提醒固定 09:00');
        expect(p.scheduled.minute, 0);
        expect(p.scheduled.second, 0);
      }
      // 触发日期：12-08 / 12-12 / 12-14 / 12-15 / 12-16
      expect(plan[0].scheduled, DateTime(2026, 12, 8, 9));
      expect(plan[1].scheduled, DateTime(2026, 12, 12, 9));
      expect(plan[2].scheduled, DateTime(2026, 12, 14, 9));
      expect(plan[3].scheduled, DateTime(2026, 12, 15, 9));
      expect(plan[4].scheduled, DateTime(2026, 12, 16, 9));
      // 类型：前 4 条提前，最后 1 条逾期
      expect(plan.take(4).every((p) => p.kind == ReminderKind.before), isTrue);
      expect(plan[4].kind, ReminderKind.overdue);
    });

    test('深链 payload 指向账单详情', () {
      final plan = reminderPlanForBill(billId: 42, dueDate: due, now: DateTime(2026, 11, 1));
      for (final p in plan) {
        expect(p.payload, '/bills/42');
      }
    });

    test('文案：提前 N 天 / 当天 / 逾期第 N 天', () {
      final plan = reminderPlanForBill(billId: 1, dueDate: due, now: DateTime(2026, 11, 1));
      expect(plan[0].title, contains('7 天'));
      expect(plan[1].title, contains('3 天'));
      expect(plan[2].title, contains('1 天'));
      expect(plan[3].title, contains('今天'));
      expect(plan[4].title, contains('逾期'));
    });

    test('只保留晚于 now 的提醒（已过去的时间点不再排）', () {
      // now = 12-13 10:00 → -7（12-08）/ -3（12-12）已过，只剩 -1 / 当天 / 逾期 3 条
      final plan = reminderPlanForBill(
        billId: 42,
        dueDate: due,
        now: DateTime(2026, 12, 13, 10),
      );
      expect(plan.length, 3);
      expect(plan[0].scheduled, DateTime(2026, 12, 14, 9));
      expect(plan[1].scheduled, DateTime(2026, 12, 15, 9));
      expect(plan[2].scheduled, DateTime(2026, 12, 16, 9));
    });

    test('账单已完全逾期超过 1 天 → 不再排任何提醒', () {
      final plan = reminderPlanForBill(billId: 42, dueDate: due, now: DateTime(2026, 12, 20));
      expect(plan, isEmpty);
    });
  });

  group('planForUpcomingBills（未来 N 期汇总，适配 iOS 64 条上限）', () {
    test('3 期 × 5 条 = 15 条，billId 重复时 id 不冲突', () {
      final bills = List.generate(3, (i) => UpcomingBill(id: 100 + i, dueDate: DateTime(2027, 1, 15 + i * 0)));
      final plan = planForUpcomingBills(
        bills: bills,
        now: DateTime(2026, 12, 1),
        maxPerBill: 5,
        maxTotal: 60,
      );
      expect(plan.length, 15);
      final ids = plan.map((p) => p.id).toSet();
      expect(ids.length, 15, reason: 'id 必须全局唯一');
    });

    test('超出 maxTotal 时截断（64 条上限保护）', () {
      final bills = List.generate(20, (i) => UpcomingBill(id: i + 1, dueDate: DateTime(2027, 1, 1).add(Duration(days: i * 15))));
      final plan = planForUpcomingBills(bills: bills, now: DateTime(2026, 12, 1), maxPerBill: 5, maxTotal: 60);
      expect(plan.length, lessThanOrEqualTo(60));
    });

    test('已过期的账单只排逾期提醒', () {
      final bills = [UpcomingBill(id: 7, dueDate: DateTime(2026, 11, 20))];
      final plan = planForUpcomingBills(bills: bills, now: DateTime(2026, 12, 1), maxPerBill: 5, maxTotal: 60);
      // 12-01 距 11-20 逾期 11 天 > 1，逾期第 1 天（11-21 09:00）也已过 → 不排任何提醒
      expect(plan, isEmpty);
    });
  });

  group('ReminderConfig 可配置档位（原型 s-remind）', () {
    final due = DateTime(2026, 12, 15);
    final now = DateTime(2026, 11, 1);

    test('自定义提前档位 + 通知时刻', () {
      const config = ReminderConfig(beforeDays: {5, 0}, hour: 18);
      final plan = reminderPlanForBill(
        billId: 42,
        dueDate: due,
        now: now,
        config: config,
      );
      // 提前 5 天 + 当天 + 逾期 1 天 = 3 条
      expect(plan.length, 3);
      expect(plan.map((p) => p.scheduled).toList(), [
        DateTime(2026, 12, 10, 18),
        DateTime(2026, 12, 15, 18),
        DateTime(2026, 12, 16, 18),
      ]);
      for (final p in plan) {
        expect(p.scheduled.hour, 18);
      }
    });

    test('关闭交租日当天档位 → 不排当天提醒', () {
      const config = ReminderConfig(beforeDays: {7, 3, 1});
      final plan = reminderPlanForBill(
        billId: 42,
        dueDate: due,
        now: now,
        config: config,
      );
      expect(plan.any((p) => p.scheduled.day == 15), isFalse);
      expect(plan.length, 4); // 3 提前 + 1 逾期
    });

    test('逾期每日模式按天排，受 id 空间上限保护', () {
      const config = ReminderConfig(beforeDays: {0}, overdueDaily: true, overdueMaxDays: 5);
      final plan = reminderPlanForBill(
        billId: 42,
        dueDate: due,
        now: now,
        config: config,
      );
      // 当天 + 逾期第 1~5 天 = 6 条
      expect(plan.length, 6);
      expect(plan.where((p) => p.kind == ReminderKind.overdue).length, 5);
      final overlap = plan.map((p) => p.id).toSet();
      expect(overlap.length, 6, reason: 'id 不冲突');
    });

    test('planForUpcomingBills 透传配置', () {
      const config = ReminderConfig(beforeDays: {1}, hour: 8);
      final plan = planForUpcomingBills(
        bills: [UpcomingBill(id: 1, dueDate: due)],
        now: now,
        config: config,
      );
      expect(plan.every((p) => p.scheduled.hour == 8), isTrue);
      expect(plan.any((p) => p.title.contains('1 天后到期')), isTrue);
    });
  });
}
