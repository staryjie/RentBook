/// 提供者 —— 数据库与应用级单例（M1/M2）
///
/// 数据库整表流由 watchContracts / watchBills 直接给出；后续统计提供者按同模式扩展。
library;

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_database.dart';
import '../data/billing_repository.dart';
import '../data/contract_repository.dart';
import '../data/export_service.dart';
import '../data/import_service.dart';
import '../data/reminder_repository.dart';
import '../data/settings_repository.dart';
import '../domain/contract.dart';

/// 全局数据库单例；测试里可用 ProviderScope(overrides: [appDatabaseProvider.overrideWithValue(...)])
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// 账单业务仓库（与数据库同生命周期）
final Provider<BillingRepository> billingRepositoryProvider =
    Provider<BillingRepository>((ref) {
  final repo = BillingRepository(ref.watch(appDatabaseProvider));
  return repo;
});

/// 合同子资源仓库（调价/固定项/室友/押金/结束/续租，M5）
final Provider<ContractRepository> contractRepositoryProvider =
    Provider<ContractRepository>((ref) {
  return ContractRepository(
    ref.watch(appDatabaseProvider),
    billing: ref.watch(billingRepositoryProvider),
  );
});

/// 导出与备份服务（CSV/月账单/JSON 备份恢复，M6）
final Provider<ExportService> exportServiceProvider =
    Provider<ExportService>((ref) {
  return ExportService(ref.watch(appDatabaseProvider));
});

/// 应用设置仓库（提醒档位/时刻/逾期策略，原型 s-remind）
final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

/// 提醒仓库（注入设置仓库：档位/时刻由设置驱动）
final Provider<ReminderRepository> reminderRepositoryProvider =
    Provider<ReminderRepository>((ref) {
  return ReminderRepository(
    ref.watch(appDatabaseProvider),
    settings: ref.watch(settingsRepositoryProvider),
  );
});

/// 历史账单导入服务（CSV 解析映射 / 手动补录写入，M7）
final Provider<ImportService> importServiceProvider =
    Provider<ImportService>((ref) {
  return ImportService(ref.watch(appDatabaseProvider));
});

/// 合同列表流（进行中在前，创建时间倒序）
final StreamProvider<List<Contract>> contractsProvider =
    StreamProvider<List<Contract>>(
  (ref) => ref.watch(appDatabaseProvider).watchContracts(),
);

/// 账单列表流（联账期与合同标题，交租日倒序；可选状态过滤）
final StreamProviderFamily<List<BillView>, List<BillDbStatus>?>
    billsProvider = StreamProvider.family<List<BillView>, List<BillDbStatus>?>(
  (ref, statuses) => ref
      .watch(billingRepositoryProvider)
      .watchBills(statuses: statuses),
);

// ============ M10 外观主题 ============

/// 主题模式持久化 key（SharedPreferences）
const String kThemeModeKey = 'theme_mode';

/// 当前主题模式（system/light/dark）；启动时异步从 SP 恢复
final NotifierProvider<ThemeModeNotifier, ThemeMode> themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// 主题模式状态：读写 SharedPreferences，变更即时生效
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    // 异步恢复持久化值（首帧先跟随系统，恢复后无缝切换）
    Future(() async {
      final sp = SharedPreferencesAsync();
      final raw = await sp.getString(kThemeModeKey);
      if (raw != null && state.modeName != raw) {
        state = ThemeModeNotifier.fromName(raw);
      }
    });
    return ThemeMode.system;
  }

  /// 切换主题并持久化
  Future<void> set(ThemeMode mode) async {
    state = mode;
    final sp = SharedPreferencesAsync();
    await sp.setString(kThemeModeKey, mode.modeName);
  }

  /// 'system' | 'light' | 'dark' → ThemeMode（容错回退 system）
  static ThemeMode fromName(String? raw) => switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
}

/// ThemeMode 的序列化名
extension ThemeModeName on ThemeMode {
  /// 'system' | 'light' | 'dark'
  String get modeName => switch (this) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
}
