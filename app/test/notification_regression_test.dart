/// 通知批回归测试（2026-12）：
/// ① 精准撤销 id 区间规则（cancelForBill 与引擎共用 reminderIdsForBill）
/// ② 公共重排 helper 的 granted 分支：有权限排期 / 无权限只清空不排期
/// ③ settings 注入：总开关关闭不排期 / currentConfig 读取自定义档位与时刻
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/billing_repository.dart';
import 'package:rentbook/data/reminder_repository.dart';
import 'package:rentbook/data/settings_repository.dart';
import 'package:rentbook/domain/reminder_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reminderIdsForBill（标记已交精准撤销）', () {
    test('覆盖 billId*10+0..9 共 10 个，且与相邻账单不重叠', () {
      final a = reminderIdsForBill(42);
      final b = reminderIdsForBill(43);
      expect(a, List<int>.generate(10, (i) => 420 + i));
      expect(a.toSet().intersection(b.toSet()), isEmpty,
          reason: '不能误伤相邻账单');
    });

    test('覆盖引擎生成的全部提醒 id（逾期每日最多 10 条也不漏）', () {
      const config = ReminderConfig(
        beforeDays: {7, 3, 1, 0},
        overdueDaily: true,
        overdueMaxDays: 6,
      );
      final plan = reminderPlanForBill(
        billId: 7,
        dueDate: DateTime(2026, 12, 15),
        now: DateTime(2026, 11, 1),
        config: config,
      );
      final cancellable = reminderIdsForBill(7).toSet();
      for (final item in plan) {
        expect(cancellable.contains(item.id), isTrue,
            reason: '引擎排的每条 id 都必须能被 cancelForBill 撤销');
      }
    });
  });

  group('rescheduleReminders（公共重排口径）', () {
    late AppDatabase db;
    late BillingRepository billing;
    late ReminderRepository reminder;
    late _FakeSink sink;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      billing = BillingRepository(db);
      reminder = ReminderRepository(db);
      sink = _FakeSink();
    });
    tearDown(() async => db.close());

    Future<int> seedContract() async {
      final now = DateTime.now();
      // 用相对日期种子，保证交租日落在未来 2 天内（不受测试运行时刻影响）
      final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 40));
      final payDay = now.day + 2 > 28 ? 1 : now.day + 2;
      final id = await db.createContract(ContractsCompanion.insert(
        title: '测试合同',
        monthlyRentCents: 260000,
        startDate: start,
        endDate: start.add(const Duration(days: 365)),
        paymentDay: Value(payDay),
        status: ContractDbStatus.active,
      ));
      await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
            contractId: id,
            monthlyRentCents: 260000,
            waterUnitPrice: 5.5,
            elecUnitPrice: 1.2,
            effectiveFrom: start,
          ));
      // ensurePeriods 只建账期不建账单；upcomingBills 查 bills 表，需生成至少一张账单
      await billing.ensurePeriods(id);
      final periods = await (db.select(db.billingPeriods)
            ..where((t) => t.contractId.equals(id)))
          .get();
      for (final p in periods) {
        await billing.generateBill(p.id);
      }
      return id;
    }

    test('权限已授予：先 cancelAll 再按计划 scheduleAll，返回排入条数', () async {
      await seedContract();
      final count = await rescheduleReminders(
        db: db,
        billing: billing,
        reminder: reminder,
        sink: sink,
        granted: true,
      );
      expect(sink.cancelCalls, 1);
      expect(sink.scheduleCalls, 1);
      expect(count, sink.lastPlan!.length);
      expect(count, greaterThan(0), reason: '有未来账期时应排入提醒');
    });

    test('权限被拒：只 cancelAll，绝不 scheduleAll（修复假成功残留）', () async {
      await seedContract();
      final count = await rescheduleReminders(
        db: db,
        billing: billing,
        reminder: reminder,
        sink: sink,
        granted: false,
      );
      expect(sink.cancelCalls, 1);
      expect(sink.scheduleCalls, 0, reason: '无权限不能排期');
      expect(count, 0);
    });

    test('总开关关闭：kReminderEnabled=false 时 buildPlan 返回空', () async {
      await seedContract();
      // 控制组：未注入 settings 时应有排期，证明空列表确由总开关造成
      expect(await reminder.buildPlan(), isNotEmpty);
      final settings = SettingsRepository(db);
      await settings.setBool(kReminderEnabled, false);
      final configuredReminder = ReminderRepository(db, settings: settings);
      expect(await configuredReminder.buildPlan(), isEmpty,
          reason: '总开关关闭时即使有未来账单也不排期');
    });

    test('注入 settings 后 currentConfig 读取自定义档位/时刻/逾期策略', () async {
      final settings = SettingsRepository(db);
      await settings.setIntSet(kReminderBeforeDays, {3, 0});
      await settings.set(kReminderHour, '18');
      await settings.setBool(kReminderOverdueDaily, true);
      final configuredReminder = ReminderRepository(db, settings: settings);
      final config = await configuredReminder.currentConfig();
      expect(config.beforeDays, {3, 0});
      expect(config.hour, 18);
      expect(config.overdueDaily, isTrue);
    });
  });
}

/// 假通知端：只记录调用，不触达插件
class _FakeSink implements ReminderNotificationSink {
  int cancelCalls = 0;
  int scheduleCalls = 0;
  List<ReminderPlanItem>? lastPlan;

  @override
  Future<void> cancelAll() async => cancelCalls++;

  @override
  Future<void> scheduleAll(List<ReminderPlanItem> plan) async {
    scheduleCalls++;
    lastPlan = plan;
  }
}
