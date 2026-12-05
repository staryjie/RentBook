/// 提供者 —— 数据库与应用级单例（M1）
///
/// 数据库整表流由 watchContracts 直接给出；后续账单/统计提供者按同模式扩展。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../domain/contract.dart';

/// 全局数据库单例；测试里可用 ProviderScope(overrides: [appDatabaseProvider.overrideWithValue(...)])
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// 合同列表流（进行中在前，创建时间倒序）
final StreamProvider<List<Contract>> contractsProvider =
    StreamProvider<List<Contract>>(
  (ref) => ref.watch(appDatabaseProvider).watchContracts(),
);
