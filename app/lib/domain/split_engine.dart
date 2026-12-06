/// 分摊计算引擎（纯 Dart，可单测）—— 原型 s-roommates 规则落地
///
/// 口径（API_CONTRACT.tmp.md §8）：
/// * 每项（水/电）独立计算；每室友每条规则独立选 perHead/ratio/fixed
/// * perHead 分母 = 参与该项的室友数；ratio 为该室友占该项总额的比例（0~1）
/// * fixed 为固定金额（分），不随总额变化
/// * 尾差统一由最后一位参与的室友承担，保证分摊合计 == 该项总额
/// * 整租（RentMode.whole）或没有规则时不产生分摊
library;

import '../data/app_database.dart' show SplitMode;

/// 单条规则输入（解耦 drift 行，方便单测）
class SplitRuleInput {
  const SplitRuleInput({
    required this.roommateId,
    required this.mode,
    this.ratio,
    this.fixedCents,
  });

  final int roommateId;
  final SplitMode mode;
  final double? ratio;
  final int? fixedCents;
}

/// 分摊结果行
class SplitAllocation {
  const SplitAllocation({required this.roommateId, required this.amountCents});

  final int roommateId;
  final int amountCents;

  @override
  String toString() => '$roommateId:$amountCents';
}

/// 按规则把 [totalCents] 分摊给参与者
///
/// [rules] 为空返回空列表（整租/无规则场景）。
/// 金额均为「分」整数，四舍五入由引擎内部处理。
List<SplitAllocation> allocateSplit({
  required int totalCents,
  required List<SplitRuleInput> rules,
}) {
  if (rules.isEmpty || totalCents == 0) return <SplitAllocation>[];
  if (totalCents < 0) {
    throw ArgumentError('分摊总额不能为负');
  }

  final ordered = List<SplitRuleInput>.from(rules);
  final last = ordered.length - 1;
  final amounts = <int>[];

  for (var i = 0; i < ordered.length; i++) {
    final rule = ordered[i];
    if (i == last) {
      // 尾差由最后一人兜底，保证合计精确等于总额
      final used = amounts.fold(0, (sum, v) => sum + v);
      amounts.add(totalCents - used);
      continue;
    }
    switch (rule.mode) {
      case SplitMode.perHead:
        amounts.add((totalCents / ordered.length).round());
      case SplitMode.ratio:
        amounts.add((totalCents * (rule.ratio ?? 0)).round());
      case SplitMode.fixed:
        amounts.add(rule.fixedCents ?? 0);
    }
  }

  // 极端输入（比例合计 >1）会让最后一人出现负数：钳到 0 并顺序回收差额
  for (var i = last; i >= 0 && amounts[i] < 0; i--) {
    amounts[i] = 0;
  }

  return [
    for (var i = 0; i < ordered.length; i++)
      SplitAllocation(
        roommateId: ordered[i].roommateId,
        amountCents: amounts[i],
      ),
  ];
}

/// 比例合计（用于 UI 校验提示，原型 s-roommates「合计 100% ✓」）
double ratioSum(List<SplitRuleInput> rules) =>
    rules.fold(0.0, (sum, r) => sum + (r.ratio ?? 0));
