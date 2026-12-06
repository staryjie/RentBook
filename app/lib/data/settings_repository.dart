/// 应用设置仓库 —— app_settings KV 读写（原型 s-remind 提醒配置）
///
/// 所有设置以字符串存储，业务层负责解析；默认值在 key 常量旁定义。
/// 与主题模式（SharedPreferences）分离：业务设置随 JSON 备份一起迁移。
library;

import 'package:drift/drift.dart';

import 'app_database.dart';

const String kReminderEnabled = 'reminder.enabled';
const String kReminderBeforeDays = 'reminder.beforeDays';
const String kReminderHour = 'reminder.hour';
const String kReminderOverdueDaily = 'reminder.overdueDaily';
const String kReminderOverdueMaxDays = 'reminder.overdueMaxDays';
const String kContractExpireDays = 'contract.expireRemindDays';

/// 默认值（与原型 s-remind 展示一致）
const Map<String, String> kSettingDefaults = {
  kReminderEnabled: 'true',
  kReminderBeforeDays: '7,3,1,0',
  kReminderHour: '9',
  kReminderOverdueDaily: 'false',
  kReminderOverdueMaxDays: '30',
  kContractExpireDays: '30',
};

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// 读取设置；未设置时返回默认值（不会返回 null 除非 key 未知）
  Future<String?> get(String key) async {
    final row = await (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value ?? kSettingDefaults[key];
  }

  /// 读取 bool 设置（'true' → true，其余 false）
  Future<bool> getBool(String key) async => (await get(key)) == 'true';

  /// 读取 int 设置，解析失败回退默认值
  Future<int> getInt(String key) async {
    final raw = await get(key);
    return int.tryParse(raw ?? '') ?? int.tryParse(kSettingDefaults[key] ?? '') ?? 0;
  }

  /// 读取逗号分隔的整数集合（提前档位）
  Future<Set<int>> getIntSet(String key) async {
    final raw = await get(key);
    if (raw == null || raw.trim().isEmpty) return <int>{};
    return raw.split(',').map((s) => int.tryParse(s.trim())).whereType<int>().toSet();
  }

  Future<void> set(String key, String value) async {
    await _db.into(_db.appSettings).insert(
          AppSettingsCompanion.insert(key: key, value: value),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<void> setBool(String key, bool value) => set(key, value.toString());

  Future<void> setIntSet(String key, Set<int> values) {
    final sorted = values.toList()..sort((a, b) => b.compareTo(a));
    return set(key, sorted.join(','));
  }

  Future<void> remove(String key) async {
    await (_db.delete(_db.appSettings)..where((t) => t.key.equals(key))).go();
  }
}
