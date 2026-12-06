/// M7 域层测试 —— 月份/金额/用量/状态解析 + 预览校验规则
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/domain/import_models.dart';

void main() {
  group('parseImportMonth 月份解析', () {
    test('支持 2026-07 / 2026/7 / 2026年7月 / 2026.7', () {
      expect(parseImportMonth('2026-07'), DateTime(2026, 7));
      expect(parseImportMonth('2026/7'), DateTime(2026, 7));
      expect(parseImportMonth('2026年7月'), DateTime(2026, 7));
      expect(parseImportMonth('2026.7'), DateTime(2026, 7));
    });

    test('带日取年月（2026-7-15 → 2026-07）', () {
      expect(parseImportMonth('2026-7-15'), DateTime(2026, 7));
    });

    test('非法输入返回 null', () {
      expect(parseImportMonth(''), isNull);
      expect(parseImportMonth('abc'), isNull);
      expect(parseImportMonth('2026-13'), isNull);
      expect(parseImportMonth('99-1'), isNull);
      expect(parseImportMonth('1999-12'), isNull); // 年份下限
      expect(parseImportMonth('2100-01'), isNull); // 年份上限
    });
  });

  group('parseImportAmount 金额解析', () {
    test('支持 ¥2,600 / 2600 / 2,600.5（元 → 分）', () {
      expect(parseImportAmount('¥2,600'), 260000);
      expect(parseImportAmount('2600'), 260000);
      expect(parseImportAmount('2,600.5'), 260050);
      expect(parseImportAmount(' 54.4 '), 5440);
    });

    test('非法/负数返回 null', () {
      expect(parseImportAmount(''), isNull);
      expect(parseImportAmount('abc'), isNull);
      expect(parseImportAmount('-100'), isNull);
    });
  });

  group('parseImportUsage 用量解析', () {
    test('允许 1 位小数、拒绝负数', () {
      expect(parseImportUsage('9.9'), 9.9);
      expect(parseImportUsage('116.8'), 116.8);
      expect(parseImportUsage('-1'), isNull);
      expect(parseImportUsage('x'), isNull);
    });
  });

  group('parseImportStatus 状态解析', () {
    test('已交/待交/逾期/变体/空 → 默认已交', () {
      expect(parseImportStatus('已交'), ImportStatus.paid);
      expect(parseImportStatus(''), ImportStatus.paid);
      expect(parseImportStatus(null), ImportStatus.paid);
      expect(parseImportStatus('paid'), ImportStatus.paid);
      expect(parseImportStatus('待交'), ImportStatus.pending);
      expect(parseImportStatus('未交'), ImportStatus.pending);
      expect(parseImportStatus('pending'), ImportStatus.pending);
      expect(parseImportStatus('逾期'), ImportStatus.overdue);
      expect(parseImportStatus('overdue'), ImportStatus.overdue);
    });
  });

  group('previewImport 预览校验', () {
    ImportRow row({
      DateTime? month,
      int rent = 260000,
      double? wUsage,
      int? wFee,
      double? eUsage,
      int? eFee,
      int fixed = 0,
      int? line,
    }) =>
        ImportRow(
          month: month ?? DateTime(2026, 7),
          rentCents: rent,
          waterUsage: wUsage,
          waterCents: wFee,
          elecUsage: eUsage,
          elecCents: eFee,
          fixedCents: fixed,
          sourceLine: line,
        );

    test('正常行通过（无 issue）', () {
      final p = previewImport(rows: [row()], existingMonthKeys: {});
      expect(p.valid, 1);
      expect(p.errors, 0);
      expect(p.writable, 1);
    });

    test('房租 ≤ 0 报错阻断该行', () {
      final p = previewImport(rows: [row(rent: 0)], existingMonthKeys: {});
      expect(p.errors, 1);
      expect(p.checks.single.row, isNull);
      expect(p.writable, 0);
    });

    test('已有同月账单 → warning 且不计入 writable', () {
      final p = previewImport(
        rows: [row(month: DateTime(2026, 7))],
        existingMonthKeys: {'2026-07'},
      );
      expect(p.errors, 0);
      expect(p.warnings, 1);
      expect(p.duplicates, 1);
      expect(p.writable, 0); // 跳过不写入
      expect(p.checks.single.row, isNotNull); // 行本身合法
    });

    test('批内同月重复 → warning 只导第一条', () {
      final p = previewImport(
        rows: [
          row(month: DateTime(2026, 7), line: 2),
          row(month: DateTime(2026, 7), line: 3),
        ],
        existingMonthKeys: {},
      );
      // 第二行报 warning（与第一行同月）；两条都过校验（warning 不阻断），
      // 写入阶段按「先到先得」落库：writeImport 命中同月既有账单即跳过，
      // 所以实际只导入第一条。writable 统计的是「通过校验且非库内重复」，
      // 批内重复要到写入时才去掉，故这里等于 2。
      expect(p.writable, 2);
      expect(
        p.checks.where((c) => c.hasWarning).length,
        1,
        reason: '只有第二行报同月重复 warning',
      );
    });

    test('只有用量没有金额 → warning 按 0 计费', () {
      final p = previewImport(
        rows: [row(wUsage: 9.9)],
        existingMonthKeys: {},
      );
      expect(p.errors, 0);
      expect(p.warnings, 1);
      expect(p.writable, 1);
    });

    test('用量 ≤ 0 报错', () {
      final p = previewImport(
        rows: [row(wUsage: 0)],
        existingMonthKeys: {},
      );
      expect(p.errors, 1);
    });

    test('合计 = 房租 + 水电 + 固定', () {
      expect(
        row(wFee: 5440, eFee: 14010, fixed: 3000).totalCents,
        260000 + 5440 + 14010 + 3000,
      );
    });
  });
}
