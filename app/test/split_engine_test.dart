/// 分摊引擎单测（原型 s-roommates 规则落地）
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/data/app_database.dart' show SplitMode;
import 'package:rentbook/domain/split_engine.dart';

void main() {
  SplitRuleInput head(int id) => SplitRuleInput(
        roommateId: id,
        mode: SplitMode.perHead,
      );
  SplitRuleInput ratio(int id, double r) => SplitRuleInput(
        roommateId: id,
        mode: SplitMode.ratio,
        ratio: r,
      );
  SplitRuleInput fixed(int id, int cents) => SplitRuleInput(
        roommateId: id,
        mode: SplitMode.fixed,
        fixedCents: cents,
      );

  test('无规则/零额 → 空列表', () {
    expect(allocateSplit(totalCents: 100, rules: const []), isEmpty);
    expect(allocateSplit(totalCents: 0, rules: [head(1)]), isEmpty);
  });

  test('负数总额抛 ArgumentError', () {
    expect(
      () => allocateSplit(totalCents: -1, rules: [head(1)]),
      throwsArgumentError,
    );
  });

  test('perHead 平分且尾差归最后一人，合计精确等于总额', () {
    final result =
        allocateSplit(totalCents: 100, rules: [head(1), head(2), head(3)]);
    expect(result, hasLength(3));
    expect(result.map((e) => e.amountCents).fold(0, (a, b) => a + b), 100);
    expect(result.last.amountCents, 34); // 33/33/34
  });

  test('ratio 按比例分摊，尾差归最后一人', () {
    final result = allocateSplit(
      totalCents: 900,
      rules: [ratio(1, 0.3), ratio(2, 0.7)],
    );
    expect(result[0].amountCents, 270);
    expect(result[1].amountCents, 630);
  });

  test('fixed 固定额不随总额变化，剩余归最后一人', () {
    final result = allocateSplit(
      totalCents: 1000,
      rules: [fixed(1, 200), head(2)],
    );
    expect(result[0].amountCents, 200);
    expect(result[1].amountCents, 800);
  });

  test('比例合计 >1 导致负值 → 钳零', () {
    final result = allocateSplit(
      totalCents: 100,
      rules: [ratio(1, 0.9), ratio(2, 0.9)],
    );
    expect(result.every((e) => e.amountCents >= 0), isTrue);
  });

  test('ratioSum 汇总比例供 UI 校验', () {
    expect(ratioSum([ratio(1, 0.3), ratio(2, 0.7)]), closeTo(1.0, 0.00001));
  });
}
