/// 设置仓库单测（原型 s-remind 配置持久化）
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/data/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test('未写入时返回默认值', () async {
    expect(await repo.get(kReminderEnabled), 'true');
    expect(await repo.getBool(kReminderEnabled), isTrue);
    expect(await repo.getInt(kReminderHour), 9);
    expect((await repo.getIntSet(kReminderBeforeDays))..toList(),
        unorderedEquals([7, 3, 1, 0]));
  });

  test('未知 key 返回 null', () async {
    expect(await repo.get('unknown.key'), isNull);
    expect(await repo.getInt('unknown.key'), 0);
  });

  test('写入后覆盖默认值并落库', () async {
    await repo.setBool(kReminderEnabled, false);
    await repo.set(kReminderHour, '18');
    expect(await repo.getBool(kReminderEnabled), isFalse);
    expect(await repo.getInt(kReminderHour), 18);
    final row = await (db.select(db.appSettings)
          ..where((t) => t.key.equals(kReminderHour)))
        .getSingle();
    expect(row.value, '18');
  });

  test('setIntSet 降序去重写入，getIntSet 读回', () async {
    await repo.setIntSet(kReminderBeforeDays, {1, 7, 3});
    expect(await repo.get(kReminderBeforeDays), '7,3,1');
    expect((await repo.getIntSet(kReminderBeforeDays))..toList(),
        [7, 3, 1]);
  });

  test('空集合写入空串，读回空集合而非默认值', () async {
    await repo.setIntSet(kReminderBeforeDays, <int>{});
    expect(await repo.get(kReminderBeforeDays), '');
    expect(await repo.getIntSet(kReminderBeforeDays), isEmpty);
  });

  test('remove 后回到默认值', () async {
    await repo.set(kReminderHour, '23');
    await repo.remove(kReminderHour);
    expect(await repo.getInt(kReminderHour), 9);
  });
}
