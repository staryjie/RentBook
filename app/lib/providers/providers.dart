/// 提供者 —— 数据库与应用级单例（M1/M2）
///
/// 数据库整表流由 watchContracts / watchBills 直接给出；后续统计提供者按同模式扩展。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../data/billing_repository.dart';
import '../data/contract_repository.dart';
import '../data/export_service.dart';
import '../data/import_service.dart';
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
  return ContractRepository(ref.watch(appDatabaseProvider));
});

/// 导出与备份服务（CSV/月账单/JSON 备份恢复，M6）
final Provider<ExportService> exportServiceProvider =
    Provider<ExportService>((ref) {
  return ExportService(ref.watch(appDatabaseProvider));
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
