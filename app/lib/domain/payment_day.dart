/// 交租日变更的生效日规则（纯 Dart，可单测）
///
/// 规则（原型 sh-payday / FEATURES.md F-01c）：
/// * 存在账期时，自「最近账期的期末 +1 天（即下一账期首日）」起生效；
/// * 没有任何账期时（新合同、账期尚未生成），退化为「明天」；
/// * 统一归一到 00:00，避免 periodEnd 自带的 23:59:59 被当作生效时刻。
///
/// 已生成的账单不受影响；历史账单不回溯。
library;

import '../domain/billing_engine.dart' show dayStart;

/// 计算交租日变更的生效日。
///
/// [latestPeriodEnd] 传最近账期的期末；为 null 表示无账期。
/// [now] 仅用于无账期时的「明天」基准，便于测试注入。
DateTime nextEffectiveDate(DateTime? latestPeriodEnd, {DateTime? now}) {
  final base = latestPeriodEnd ?? (now ?? DateTime.now());
  return dayStart(base).add(const Duration(days: 1));
}
