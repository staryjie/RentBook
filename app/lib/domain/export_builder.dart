/// CSV / 月账单文本生成器 —— 纯 Dart，无 IO 依赖（M6）
///
/// * CSV 采用 UTF-8 + BOM 导出（Excel 中文兼容），字段用 RFC 4180 转义
/// * 月账单文本：可分享给室友/房东的纯文本账单（含分摊明细）
/// * 金额统一「元」字符串（分→元，两位小数），读数保留 1 位小数
library;

import '../core/money.dart';

/// CSV 单元格转义：含 逗号/引号/换行 时用双引号包裹，内部引号翻倍（RFC 4180）
String csvEscape(Object? v) {
  final s = v?.toString() ?? '';
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// 拼装 CSV 行
String csvRow(List<Object?> cells) => cells.map(csvEscape).join(',');

/// CSV 表头（账单流水表）
const kBillCsvHeader = [
  '账单ID', '合同', '账期开始', '账期结束', '交租日', '房租(元)', '水费(元)',
  '电费(元)', '固定项(元)', '调整(元)', '合计(元)', '状态', '支付方式', '支付时间', '备注',
];

/// 单条账单 → CSV 行字段
typedef BillCsvEntry = ({
  int id,
  String contractTitle,
  DateTime periodStart,
  DateTime periodEnd,
  DateTime dueDate,
  int rentCents,
  int waterCents,
  int elecCents,
  int fixedCents,
  int adjustCents,
  int totalCents,
  String statusLabel,
  String? payMethod,
  DateTime? paidAt,
  String? note,
});

String _ymd(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

String? _optYmd(DateTime? t) => t == null ? null : _ymd(t);

/// 全部账单 → CSV 文本（含表头；BOM 由调用方写文件时加）
String buildBillsCsv(List<BillCsvEntry> bills) {
  final buf = StringBuffer()..writeln(csvRow(kBillCsvHeader));
  for (final b in bills) {
    buf.writeln(csvRow([
      b.id,
      b.contractTitle,
      _ymd(b.periodStart),
      _ymd(b.periodEnd),
      _ymd(b.dueDate),
      formatCents(b.rentCents, symbol: ''),
      formatCents(b.waterCents, symbol: ''),
      formatCents(b.elecCents, symbol: ''),
      formatCents(b.fixedCents, symbol: ''),
      formatCents(b.adjustCents, symbol: ''),
      formatCents(b.totalCents, symbol: ''),
      b.statusLabel,
      b.payMethod ?? '',
      _optYmd(b.paidAt) ?? '',
      b.note ?? '',
    ]));
  }
  return buf.toString();
}

/// 月账单分摊明细行（分享文本用）
typedef SplitLine = ({String roommateName, String kindLabel, int amountCents});

/// 月账单分享文本入参
typedef MonthlyBillData = ({
  String contractTitle,
  DateTime periodStart,
  DateTime periodEnd,
  DateTime dueDate,
  int rentCents,
  int waterCents,
  int elecCents,
  int fixedCents,
  int adjustCents,
  int totalCents,
  String statusLabel,
  List<({String label, double usage, String unit, double unitPrice, int cents})> meterLines,
  List<SplitLine> splits,
  String? note,
});

/// 生成月账单分享文本（微信/剪贴板友好，纯文本）
String buildMonthlyBillText(MonthlyBillData d) {
  final buf = StringBuffer();
  buf.writeln('📄 ${_ymd(d.periodStart)} ~ ${_ymd(d.periodEnd)} 月账单 · ${d.contractTitle}');
  buf.writeln('━━━━━━━━━━━━━━━━');
  buf.writeln('🏠 基本房租：${formatCents(d.rentCents)}');
  // 水电明细优先用抄表行（带用量×单价）；CSV 导入等无抄表事件的账单，
  // 水/电金额仍计入合计，必须在文本里补一行，否则「明细对不上合计」。
  final hasWaterLine = d.meterLines.any((m) => m.label.contains('水'));
  final hasElecLine = d.meterLines.any((m) => m.label.contains('电'));
  for (final m in d.meterLines) {
    buf.writeln(
        '${m.label}：${formatCents(m.cents)}（${m.usage.toStringAsFixed(1)}${m.unit} × ${m.unitPrice.toStringAsFixed(2)}元）');
  }
  if (!hasWaterLine && d.waterCents != 0) {
    buf.writeln('💧 水费：${formatCents(d.waterCents)}');
  }
  if (!hasElecLine && d.elecCents != 0) {
    buf.writeln('⚡ 电费：${formatCents(d.elecCents)}');
  }
  if (d.fixedCents > 0) buf.writeln('🧾 固定费用：${formatCents(d.fixedCents)}');
  if (d.adjustCents != 0) {
    buf.writeln('${d.adjustCents < 0 ? '➖ 减免' : '➕ 补收'}：${formatCents(d.adjustCents)}');
  }
  buf.writeln('━━━━━━━━━━━━━━━━');
  buf.writeln('💰 应付合计：${formatCents(d.totalCents)}（${d.statusLabel} · ${_ymd(d.dueDate)}前缴清）');
  if (d.splits.isNotEmpty) {
    buf.writeln('');
    buf.writeln('👥 分摊明细：');
    final byRoommate = <String, int>{};
    for (final s in d.splits) {
      byRoommate[s.roommateName] = (byRoommate[s.roommateName] ?? 0) + s.amountCents;
    }
    byRoommate.forEach((name, cents) => buf.writeln('  · $name：${formatCents(cents)}'));
  }
  if (d.note != null && d.note!.isNotEmpty) {
    buf.writeln('');
    buf.writeln('📝 ${d.note}');
  }
  return buf.toString().trimRight();
}

/// JSON 备份的结构化数据（version/schemaVersion 供恢复校验）
class BackupPayload {
  BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
    this.files = const {},
  });

  /// 备份格式版本（恢复时校验兼容性）
  final int schemaVersion;

  /// 导出时间
  final DateTime exportedAt;

  /// 表名 → 行数组（每行为 列名→原生值）
  final Map<String, List<Map<String, Object?>>> tables;

  /// 附件文件（原设备绝对路径 → base64 内容）；换机恢复时写回沙盒并重映射路径。
  /// 旧版备份无此字段，恢复时按空处理（历史行为：仅数据、无照片）。
  final Map<String, String> files;

  Map<String, Object?> toJson() => {
        'app': 'RentBook',
        'version': schemaVersion,
        'exportedAt': exportedAt.toIso8601String(),
        'tables': tables,
        'files': files,
      };
}
