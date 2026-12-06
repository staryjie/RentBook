/// 历史账单导入（M7）—— 领域模型与纯解析函数（DESIGN.md §M7，原型 sh-import / s-import-manual 还原）
///
/// 职责（纯 Dart，无 Flutter/IO 依赖，可单测）：
/// * [ImportRow]：一条待导入的历史账单（月份 + 房租 + 水电用量/金额 + 状态 + 备注）
/// * [parseImportMonth]：宽容解析月份（2026-07 / 2026/7 / 2026年7月）
/// * [parseImportAmount]：宽容解析金额（¥2,600 / 2,600.00 / 2600）
/// * [ImportIssue]：预览校验问题（error=阻断写入 / warning=仅提示）
/// * [previewImport]：整批校验 → 逐行 [ImportCheckResult]（含同月重复检测的输入）
///
/// 业务口径（FEATURES.md F-19b）：
/// * 状态默认「已交」可改；补录默认不计入提醒（不生成提醒计划——由状态过滤天然满足）
/// * 已存在同月份账单的行跳过不重复写入（UI 提示合并或跳过，首版只做跳过）
/// * 水电支持「用量 × 单价」或「直接金额」两种来源，金额优先
library;

/// 导入行状态（默认已交）
enum ImportStatus { paid, pending, overdue }

/// 一条待导入的历史账单
class ImportRow {
  ImportRow({
    required this.month,
    required this.rentCents,
    this.waterUsage,
    this.waterCents,
    this.elecUsage,
    this.elecCents,
    this.waterMeterReading,
    this.elecMeterReading,
    this.fixedCents = 0,
    this.status = ImportStatus.paid,
    this.note,
    this.sourceLine,
  });

  /// 账单月份（任意一天均可，写入时归一到当月 1 日）
  final DateTime month;

  /// 基本房租（分）
  final int rentCents;

  /// 水用量（m³，可空——只有金额也行）
  final double? waterUsage;

  /// 水费（分，可空；金额优先于用量×单价）
  final int? waterCents;

  /// 电用量（kWh，可空）
  final double? elecUsage;

  /// 电费（分，可空）
  final int? elecCents;

  /// 抄表读数（M8 可选）：期末水表读数（可空；填了则随账单写入 meter_events，
  /// previousReading 由写入服务按读数链推导——上一条历史读数或 0）
  final double? waterMeterReading;

  /// 期末电表读数（可空，口径同水表）
  final double? elecMeterReading;

  /// 固定费用合计（分，可空默认 0）
  final int fixedCents;

  /// 状态（默认已交）
  final ImportStatus status;

  /// 备注（可空）
  final String? note;

  /// 来源 CSV 行号（1-based，含表头；手动补录为 null）
  final int? sourceLine;

  /// 合计（房租 + 水电 + 固定；缺省按 0）
  int get totalCents =>
      rentCents + (waterCents ?? 0) + (elecCents ?? 0) + fixedCents;

  /// 该行是否有任何水电数据（用量或金额任一）
  bool get hasWater => waterUsage != null || waterCents != null;
  bool get hasElec => elecUsage != null || elecCents != null;
}

/// 预览校验问题级别
enum ImportSeverity { error, warning }

/// 一条校验问题
class ImportIssue {
  ImportIssue({
    required this.severity,
    required this.message,
    this.sourceLine,
  });

  final ImportSeverity severity;
  final String message;
  final int? sourceLine;

  @override
  String toString() =>
      '${severity == ImportSeverity.error ? '✗' : '⚠'} 行$sourceLine：$message';
}

/// 单行校验结果
class ImportCheckResult {
  ImportCheckResult({required this.row, required this.issues});

  final ImportRow? row; // 有 error 时为 null
  final List<ImportIssue> issues;

  bool get ok => row != null;
  bool get hasError => issues.any((i) => i.severity == ImportSeverity.error);
  bool get hasWarning =>
      issues.any((i) => i.severity == ImportSeverity.warning);
}

/// 整批预览结果
class ImportPreview {
  ImportPreview({required this.checks, required this.duplicateMonths});

  /// 逐行结果（顺序与输入一致）
  final List<ImportCheckResult> checks;

  /// 与库中已有账单冲突的月份集合（yyyy-MM；这些行将被跳过）
  final Set<String> duplicateMonths;

  int get total => checks.length;
  int get valid => checks.where((c) => c.ok).length;
  int get errors => checks.where((c) => c.hasError).length;
  int get warnings =>
      checks.where((c) => c.hasWarning).length;
  int get duplicates =>
      checks.where((c) => c.row != null && duplicateMonths.contains(monthKey(c.row!.month))).length;

  /// 实际可写入行数 = 校验通过 且 非重复月
  int get writable => checks
      .where((c) =>
          c.ok && !duplicateMonths.contains(monthKey(c.row!.month)))
      .length;

  bool get hasBlockingError => errors > 0;
}

/// 月份归一化 key（yyyy-MM）
String monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';

/// 宽容解析月份：支持 2026-07 / 2026/7 / 2026年7月 / 2026-7-15（取年月）
///
/// 解析失败返回 null。年份限定 2000~2099 防呆。
DateTime? parseImportMonth(String input) {
  final s = input.trim();
  final m = RegExp(r'^(\d{4})\s*[年/\-\.]\s*(\d{1,2})')
      .firstMatch(s);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  if (y < 2000 || y > 2099 || mo < 1 || mo > 12) return null;
  return DateTime(y, mo);
}

/// 宽容解析金额：支持 ¥2,600 / 2,600.00 / 2600 / 2,600.5（元 → 分）
///
/// 解析失败返回 null；负数返回 null（导入不支持负金额，减免走手动调整）。
int? parseImportAmount(String input) {
  var s = input.trim().replaceAll('¥', '').replaceAll('￥', '').replaceAll(',', '');
  if (s.isEmpty) return null;
  final v = double.tryParse(s);
  if (v == null || v < 0) return null;
  return (v * 100).round();
}

/// 宽容解析读数/用量：允许 1 位小数（与录读数口径一致），负数拒绝
double? parseImportUsage(String input) {
  final v = double.tryParse(input.trim());
  if (v == null || v < 0) return null;
  return v;
}

/// 宽容解析状态：已交/待交/逾期（含常见变体），默认已交
ImportStatus parseImportStatus(String? input) {
  final s = (input ?? '').trim().toLowerCase();
  if (s.contains('待') || s.contains('未') || s == 'pending') {
    return ImportStatus.pending;
  }
  if (s.contains('逾') || s == 'overdue') return ImportStatus.overdue;
  return ImportStatus.paid; // 已交/paid/空 → 默认
}

/// 整批预览校验
///
/// [existingMonthKeys] 为该合同已有账单的月份 key 集合（yyyy-MM），
/// 命中的行标记 duplicate（跳过不写入）。
ImportPreview previewImport({
  required List<ImportRow?> rows,
  required Set<String> existingMonthKeys,
}) {
  final checks = <ImportCheckResult>[];
  final seenMonths = <String, int>{}; // 批内重复月检测

  for (final row in rows) {
    if (row == null) {
      checks.add(ImportCheckResult(
        row: null,
        issues: [ImportIssue(severity: ImportSeverity.error, message: '无法解析')],
      ));
      continue;
    }
    final issues = <ImportIssue>[];
    final key = monthKey(row.month);

    // 批内同月重复：第二条起视为重复
    final seenLine = seenMonths[key];
    if (seenLine != null) {
      issues.add(ImportIssue(
        severity: ImportSeverity.warning,
        message: '与第 $seenLine 行同月份，将只导入第一条',
        sourceLine: row.sourceLine,
      ));
    } else {
      seenMonths[key] = row.sourceLine ?? 0;
    }

    // 与库中已有账单冲突 → 跳过（warning，不阻断其他行）
    if (existingMonthKeys.contains(key)) {
      issues.add(ImportIssue(
        severity: ImportSeverity.warning,
        message: '该月份已有账单，本行将跳过',
        sourceLine: row.sourceLine,
      ));
    }

    // 房租必填且 > 0
    if (row.rentCents <= 0) {
      issues.add(ImportIssue(
        severity: ImportSeverity.error,
        message: '房租必须大于 0',
        sourceLine: row.sourceLine,
      ));
    }

    // 水电：金额与用量至少给一个；给了金额没给用量 → warning（可导入，无用量统计）
    if (row.waterCents == null && row.waterUsage == null && row.hasWater) {
      // 不可达（hasWater 定义即二者其一非空），防御保留
    }
    if (row.waterCents == null &&
        row.waterUsage != null &&
        row.waterUsage! <= 0) {
      issues.add(ImportIssue(
        severity: ImportSeverity.error,
        message: '水用量必须大于 0（或填水费金额）',
        sourceLine: row.sourceLine,
      ));
    }
    if (row.elecCents == null &&
        row.elecUsage != null &&
        row.elecUsage! <= 0) {
      issues.add(ImportIssue(
        severity: ImportSeverity.error,
        message: '电用量必须大于 0（或填电费金额）',
        sourceLine: row.sourceLine,
      ));
    }

    // 抄表读数（M8 可选）：负数拒绝（读数本身允许 0=新表）
    if (row.waterMeterReading != null && row.waterMeterReading! < 0) {
      issues.add(ImportIssue(
        severity: ImportSeverity.error,
        message: '水表读数不能为负',
        sourceLine: row.sourceLine,
      ));
    }
    if (row.elecMeterReading != null && row.elecMeterReading! < 0) {
      issues.add(ImportIssue(
        severity: ImportSeverity.error,
        message: '电表读数不能为负',
        sourceLine: row.sourceLine,
      ));
    }
    if (row.waterCents == null && row.waterUsage != null) {
      // 用量≤0 已在上方报错；此处只处理「正用量但无金额」的提示
      if (row.waterUsage! > 0) {
        issues.add(ImportIssue(
          severity: ImportSeverity.warning,
          message: '只有水用量没有单价/金额，将按 0 计费（可补录单价）',
          sourceLine: row.sourceLine,
        ));
      }
    }
    if (row.elecCents == null && row.elecUsage != null) {
      if (row.elecUsage! > 0) {
        issues.add(ImportIssue(
          severity: ImportSeverity.warning,
          message: '只有电用量没有单价/金额，将按 0 计费（可补录单价）',
          sourceLine: row.sourceLine,
        ));
      }
    }

    final hasError = issues.any((i) => i.severity == ImportSeverity.error);
    checks.add(ImportCheckResult(
      row: hasError ? null : row,
      issues: issues,
    ));
  }

  return ImportPreview(
    checks: checks,
    duplicateMonths: existingMonthKeys,
  );
}
