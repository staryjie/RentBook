/// 历史账单导入（M7）—— CSV 解析与事务写入服务（FEATURES.md F-19b）
///
/// 流程：选文件 → 读文本 → [parseCsv]（自动识别表头列）→ [previewImport]
/// → UI 确认 → [writeImport]（事务内按月映射账期写入）。
///
/// 写入口径（与原型 sh-import-csv / s-import-manual 一致）：
/// * 月份落在既有账期之外（典型：导入更早的历史月份）→ 新建「历史账期」
///   （generated=true）+ 账单，不触碰 [ensurePeriods] 的未来推演序列；
/// * 已出账月份一律跳过（预览阶段已标红过滤，写入时防御性再查），不覆盖
///   既有账单的水电/固定项——历史账单是用户已确认的账，导入不擅自改写；
/// * 状态写库；payMethod 不导入（历史账通常记不清）；note 写入。
///
/// 数据完整性防线（2026-12 审核修复）：
/// * [existingMonthKeys] 按账期覆盖的全部月份查重（跨月账期不漏判）；
/// * [writeImport] 按月份升序写入、批内同月去重、合同 id 非法直接拒绝；
/// * 抄表用量统一走 billableUsage（换表回退不产生负金额）。
library;

import 'package:drift/drift.dart';

import 'app_database.dart';
import '../domain/import_models.dart';
import '../domain/billing_engine.dart' show billableUsage;
import '../domain/split_engine.dart' show SplitRuleInput, allocateSplit;

/// CSV 解析结果
class CsvParseResult {
  CsvParseResult({
    required this.headers,
    required this.rows,
    required this.encoding,
    this.sourceLines = const [],
  });

  /// 表头（已 trim）
  final List<String> headers;

  /// 数据行（与表头对齐；短行补空、长行截断）
  final List<List<String>> rows;

  /// 实际解码用到的编码说明（GBK 支持度有限时提示用户转存 UTF-8）
  final String encoding;

  /// 每个数据行在原 CSV 里的物理行号（1-based，表头算第 1 行）。
  /// 空行会被过滤、引号内换行不产生新行，直接用 index+2 会报错误行号。
  final List<int> sourceLines;
}

/// 导入服务（持有 AppDatabase）
class ImportService {
  ImportService(this._db);

  final AppDatabase _db;

  // ============ CSV 解析 ============

  /// 解析 CSV 文本（RFC4180 简化实现：支持引号包裹、逗号转义、\r\n）
  ///
  /// 输入已是字符串（调用方从 file_picker 读文本或 dart:io 按字节解码后传入），
  /// 此处只做 BOM 剥离与分词；GBK 等编码由调用方负责（解析出乱码时 UI 提示转存 UTF-8）。
  CsvParseResult parseCsv(String raw) {
    const enc = 'UTF-8';
    // 去 BOM
    var text = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;

    final split = _splitCsvWithLines(text);
    final table = split.$1;
    final tableLineNumbers = split.$2;
    if (table.isEmpty) {
      return CsvParseResult(headers: [], rows: [], encoding: enc);
    }
    final headers = table.first.map((h) => h.trim()).toList();
    final rows = <List<String>>[];
    final sourceLines = <int>[];
    for (var i = 1; i < table.length; i++) {
      final r = table[i];
      if (!r.any((c) => c.trim().isNotEmpty)) continue; // 跳过空行，但保留原行号
      rows.add(List<String>.generate(headers.length, (k) =>
          k < r.length ? r[k].trim() : ''));
      sourceLines.add(tableLineNumbers[i]); // 物理行号（含引号内换行偏移）
    }
    return CsvParseResult(
        headers: headers, rows: rows, encoding: enc, sourceLines: sourceLines);
  }

  /// RFC4180 简易分词：引号内逗号/换行不切分，"" 转义为 "
  /// 同时返回每条逻辑记录的物理起始行号（表头=1）。
  (List<List<String>>, List<int>) _splitCsvWithLines(String text) {
    final table = <List<String>>[];
    final lineNums = <int>[];
    final row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    var i = 0;
    var line = 1;
    void endField() {
      row.add(field.toString());
      field.clear();
    }
    void endRow(int startLine) {
      endField();
      table.add(List.of(row));
      lineNums.add(startLine);
      row.clear();
    }
    var rowStart = 1;
    while (i < text.length) {
      final c = text[i];
      if (inQuotes) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(c);
          if (c == '\n') line++; // 引号内换行：计入物理行号但不结束记录
        }
      } else if (c == '"') {
        inQuotes = true;
      } else if (c == ',') {
        endField();
      } else if (c == '\r') {
        if (i + 1 < text.length && text[i + 1] == '\n') i++;
        endRow(rowStart);
        line++;
        rowStart = line;
      } else if (c == '\n') {
        endRow(rowStart);
        line++;
        rowStart = line;
      } else {
        field.write(c);
      }
      i++;
    }
    if (field.isNotEmpty || row.isNotEmpty) endRow(rowStart);
    return (table, lineNums);
  }


  // ============ 列映射（表头 → 语义列） ============

  /// CSV 表头自动映射到 ImportRow 字段（找不到返回 null）
  /// 支持：月份/账单月份/月；房租/月租/基本房租/租金；水用量/水量/用水量；
  /// 水费/水金额；电用量/电量/用电量；电费/电金额；固定/固定费用/其他费用；
  /// 状态/缴纳状态；备注/说明。
  static Map<String, int> mapHeaders(List<String> headers) {
    final patterns = <String, List<RegExp>>{
      'month': [RegExp(r'月份|账单月|^月$|month', caseSensitive: false)],
      'rent': [RegExp(r'房租|月租|基本房租|租金|rent', caseSensitive: false)],
      'waterUsage': [RegExp(r'水(用量|量)|用水', caseSensitive: false)],
      'waterFee': [RegExp(r'水费|水金额', caseSensitive: false)],
      'waterMeterReading': [RegExp(r'水表(读数|止数|数)|水读数', caseSensitive: false)],
      'elecUsage': [RegExp(r'电(量|用量)|用电', caseSensitive: false)],
      'elecFee': [RegExp(r'电费|电金额', caseSensitive: false)],
      'elecMeterReading': [RegExp(r'电表(读数|止数|数)|电读数', caseSensitive: false)],
      'fixed': [RegExp(r'固定|其他费|物业|清洁|网费', caseSensitive: false)],
      'status': [RegExp(r'状态|缴纳|status', caseSensitive: false)],
      'note': [RegExp(r'备注|说明|note', caseSensitive: false)],
    };
    final map = <String, int>{};
    for (final entry in patterns.entries) {
      for (var i = 0; i < headers.length; i++) {
        if (entry.value.any((p) => p.hasMatch(headers[i]))) {
          map[entry.key] = i;
          break;
        }
      }
    }
    return map;
  }

  /// CSV 行 → ImportRow（解析失败返回 null 并收集问题由 preview 汇总）
  ///
  /// 水电金额优先（直填金额列）；只有用量列时按合同单价折算金额
  /// （[waterPrice]/[elecPrice] 元，来自当前合同价格史）。
  /// M8：水表读数/电表读数列可选，填了则随写入生成 meter_events。
  ImportRow? rowFromCsvRow({
    required Map<String, int> cols,
    required List<String> cells,
    required int sourceLine,
    required double waterPrice,
    required double elecPrice,
  }) {
    String cell(String key) {
      final i = cols[key];
      if (i == null || i >= cells.length) return '';
      return cells[i];
    }

    final month = parseImportMonth(cell('month'));
    final rent = parseImportAmount(cell('rent'));
    if (month == null || rent == null) return null;

    final wUsage = cell('waterUsage').isEmpty
        ? null
        : parseImportUsage(cell('waterUsage'));
    final wFeeRaw = cell('waterFee').isEmpty ? null : parseImportAmount(cell('waterFee'));
    final eUsage = cell('elecUsage').isEmpty
        ? null
        : parseImportUsage(cell('elecUsage'));
    final eFeeRaw = cell('elecFee').isEmpty ? null : parseImportAmount(cell('elecFee'));
    final wReading = cell('waterMeterReading').isEmpty
        ? null
        : parseImportUsage(cell('waterMeterReading'));
    final eReading = cell('elecMeterReading').isEmpty
        ? null
        : parseImportUsage(cell('elecMeterReading'));

    // 用量 × 当前合同单价 → 金额（金额列优先）
    final wFee = wFeeRaw ??
        (wUsage == null ? null : (wUsage * waterPrice * 100).round());
    final eFee = eFeeRaw ??
        (eUsage == null ? null : (eUsage * elecPrice * 100).round());

    return ImportRow(
      month: month,
      rentCents: rent,
      waterUsage: wUsage,
      waterCents: wFee,
      elecUsage: eUsage,
      elecCents: eFee,
      waterMeterReading: wReading,
      elecMeterReading: eReading,
      fixedCents: parseImportAmount(cell('fixed')) ?? 0,
      status: parseImportStatus(cell('status')),
      note: cell('note').isEmpty ? null : cell('note'),
      sourceLine: sourceLine,
    );
  }

  // ============ 写入 ============

  /// 该合同已有账单覆盖的月份 key 集合（预览查重用）
  ///
  /// 账期可能跨自然月（如 11-14 ~ 12-13），账单归属按 periodEnd/dueDate 月份，
  /// 因此返回账期覆盖区间的所有月份 key，避免「预览说可导入、实际 written=0」。
  Future<Set<String>> existingMonthKeys(int contractId) async {
    final rows = await (_db.select(_db.bills).join([
      innerJoin(_db.billingPeriods,
          _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
    ])..where(_db.bills.contractId.equals(contractId)))
        .get();
    final keys = <String>{};
    for (final r in rows) {
      final p = r.readTable(_db.billingPeriods);
      var cur = DateTime(p.periodStart.year, p.periodStart.month);
      final end = DateTime(p.periodEnd.year, p.periodEnd.month);
      while (!cur.isAfter(end)) {
        keys.add(monthKey(cur));
        cur = DateTime(cur.year, cur.month + 1);
      }
    }
    return keys;
  }

  /// 事务写入预览通过的行，返回实际写入条数
  ///
  /// 月份与既有账期匹配 → upsert 该期账单；无匹配期 → 新建历史账期+账单。
  /// 与 [existingMonthKeys] 命中的行跳过（调用方已从预览过滤，此处防御性再查）。
  ///
  /// M8：行带抄表读数（waterMeterReading/elecMeterReading）时，同事务写入
  /// meter_events——previousReading 按读数链推导（该合同该表型 readingDate
  /// 早于本月的最近一条读数；无则 0），抄表日取当月月末（期末读数口径）。
  Future<int> writeImport(int contractId, List<ImportRow> rows) async {
    // 防御：合同 id 非法（UI 无合同补录曾传 0）直接拒绝，避免孤儿账单污染统计。
    if (contractId <= 0) {
      throw ArgumentError.value(contractId, 'contractId', '写入必须指定有效合同');
    }
    var written = 0;
    await _db.transaction(() async {
      final periods = await (_db.select(_db.billingPeriods)
            ..where((t) => t.contractId.equals(contractId))
            ..orderBy([(t) => OrderingTerm.asc(t.periodStart)]))
          .get();

      // 按月份升序处理：抄表链推导依赖「已落库且日期更早」的事件，
      // CSV 行序可能是倒序（新→旧），直接按行序写会让旧月丢基线、金额回填 0。
      final ordered = [...rows]
        ..sort((a, b) => a.month.compareTo(b.month));
      final seenMonths = <String>{}; // 批内同月防御：同合同同批只写第一条

      for (final row in ordered) {
        final mKey = monthKey(row.month);
        if (!seenMonths.add(mKey)) continue; // 批内重复月跳过，防重复账期+账单
        // 找覆盖该月的既有账期（含本批刚新建的期）
        final hit = periods.where((p) =>
            !row.month.isBefore(dayStartOf(p.periodStart)) &&
            row.month.isBefore(dayStartOf(p.periodEnd).add(const Duration(days: 1)))).toList();

        if (hit.isNotEmpty) {
          final period = hit.first;
          final existing = await (_db.select(_db.bills)
                ..where((t) => t.periodId.equals(period.id)))
              .getSingleOrNull();
          if (existing != null) {
            // 已有账单 → 跳过（不重复写入；月份由预览过滤，防御兜底）
            continue;
          }
          // 读数列回填（M8）：有基线月份按用量×单价折算；CSV 已带金额列则以
          // CSV 为准（row.waterCents 优先），仅金额缺省时用读数推算值
          final meterFees = await _writeMeterEvents(contractId, row);
          final wFill = row.waterCents ?? meterFees.$1;
          final eFill = row.elecCents ?? meterFees.$2;
          // 回填差额计入总额（row.totalCents 只含 CSV 金额列，读数推算部分需补上）
          final totalFill = row.totalCents +
              (wFill - (row.waterCents ?? 0)) +
              (eFill - (row.elecCents ?? 0));
          final billId = await _db.into(_db.bills).insert(BillsCompanion.insert(
                contractId: contractId,
                periodId: period.id,
                rentCents: row.rentCents,
                waterCents: Value(wFill),
                elecCents: Value(eFill),
                fixedCents: Value(row.fixedCents),
                totalCents: totalFill,
                status: _statusOf(row),
                note: Value(row.note),
              ));
          await (_db.update(_db.billingPeriods)
                ..where((t) => t.id.equals(period.id)))
              .write(const BillingPeriodsCompanion(generated: Value(true)));
          // P2：合租合同的历史账单也要有 splits 快照，否则分摊明细/导出为空
          await _rebuildSplitsForBill(contractId, billId, wFill, eFill);
          // F-19b：_writeMeterEvents 已在第 257 行调用（含金额回填），
          // 原第 278 行重复调用会让同月同表型读数事件写两条，已删除。
          written++;
          continue;
        }

        // 无匹配账期 → 新建历史账期（当月 1 日 ~ 月末）
        final start = DateTime(row.month.year, row.month.month);
        final end = DateTime(row.month.year, row.month.month + 1)
            .subtract(const Duration(days: 1));
        final periodId = await _db.into(_db.billingPeriods).insert(
              BillingPeriodsCompanion.insert(
                contractId: contractId,
                periodStart: start,
                periodEnd: DateTime(end.year, end.month, end.day, 23, 59, 59),
                dueDate: row.month, // 历史期以导入月份为交租日基准
                generated: const Value(true), // 导入即出账，标记已生成
              ),
            );
        final meterFees = await _writeMeterEvents(contractId, row);
        final wFill = row.waterCents ?? meterFees.$1;
        final eFill = row.elecCents ?? meterFees.$2;
        final totalFill = row.totalCents +
            (wFill - (row.waterCents ?? 0)) +
            (eFill - (row.elecCents ?? 0));
        final billId = await _db.into(_db.bills).insert(BillsCompanion.insert(
              contractId: contractId,
              periodId: periodId,
              rentCents: row.rentCents,
              waterCents: Value(wFill),
              elecCents: Value(eFill),
              fixedCents: Value(row.fixedCents),
              totalCents: totalFill,
              status: _statusOf(row),
              note: Value(row.note),
            ));
        await _rebuildSplitsForBill(contractId, billId, wFill, eFill);
        written++;
      }
    });
    return written;
  }

  /// P2：按合同当前分摊规则重建导入账单的 splits 快照（整租/无规则则清空）。
  /// 与 BillingRepository._rebuildSplits 同口径，避免历史账单分摊明细为空。
  Future<void> _rebuildSplitsForBill(
      int contractId, int billId, int waterCents, int elecCents) async {
    await (_db.delete(_db.billSplits)..where((t) => t.billId.equals(billId))).go();
    final contract = await _db.getContract(contractId);
    if (contract == null || contract.rentMode == RentMode.whole) return;
    final rules = await (_db.select(_db.splitRules)
          ..where((t) => t.contractId.equals(contractId)))
        .get();
    if (rules.isEmpty) return;
    for (final kind in SplitKind.values) {
      final kindRules = rules.where((r) => r.kind == kind).toList();
      if (kindRules.isEmpty) continue;
      final total = kind == SplitKind.water ? waterCents : elecCents;
      final allocations = allocateSplit(
        totalCents: total,
        rules: kindRules
            .map((r) => SplitRuleInput(
                  roommateId: r.roommateId,
                  mode: r.mode,
                  ratio: r.ratio,
                  fixedCents: r.fixedCents,
                ))
            .toList(),
      );
      for (final a in allocations) {
        await _db.into(_db.billSplits).insert(BillSplitsCompanion.insert(
              billId: billId,
              roommateId: a.roommateId,
              kind: kind,
              amountCents: a.amountCents,
            ));
      }
    }
  }

  /// 写入一行导入数据附带的抄表事件（M8），返回该行「有基线的用量金额」（分）
  ///
  /// * 读数链推导：取该合同该表型「readingDate 早于导入月 1 日」的最近一条
  ///   meter_event，其 reading 作为 previousReading；无历史则 0（同首装录表口径）。
  /// * 抄表日 = 导入月月末（历史期末读数）；本行未填读数则不写。
  /// * 返回值：waterCents/elecCents —— previousReading > 0（有基线）时按
  ///   (reading − prev) × 当期单价折算；首期无基线（prev=0）返回 0 不回填
  ///   （用量 = 全读数会虚增，见真机回归 M8）。调用方把返回值回填 bills 水电
  ///   金额（CSV 未带金额列时），柱状图（bills 口径）与折线（meter 口径）一致。
  Future<(int waterCents, int elecCents)> _writeMeterEvents(
      int contractId, ImportRow row) async {
    final monthStart = DateTime(row.month.year, row.month.month);
    final monthEnd = DateTime(row.month.year, row.month.month + 1)
        .subtract(const Duration(days: 1));

    // 当期单价：价格史「effectiveFrom <= 月末」最近一条，无则最早一条（同统计口径）
    final prices = await (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(contractId)))
        .get();
    prices.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));

    double unitPriceOf(MeterKind kind) {
      if (prices.isEmpty) return 0;
      final effective = prices
          .where((p) => !p.effectiveFrom.isAfter(monthEnd))
          .toList();
      final picked = effective.isNotEmpty ? effective.last : prices.first;
      return kind == MeterKind.water ? picked.waterUnitPrice : picked.elecUnitPrice;
    }

    var waterCents = 0;
    var elecCents = 0;

    Future<void> one(MeterKind kind, double? reading) async {
      if (reading == null) return;
      final prev = await (_db.select(_db.meterEvents)
            ..where((t) =>
                t.contractId.equals(contractId) &
                t.kind.equalsValue(kind) &
                t.readingDate.isSmallerThanValue(monthStart))
            ..orderBy([(t) => OrderingTerm.desc(t.readingDate)])
            ..limit(1))
          .getSingleOrNull();
      final prevReading = prev?.reading ?? 0;
      // 换表底数优先（与 billing_repository / stats 同口径）：换表后的读数从底数起算。
      final baseline = prev?.newMeterBase ?? prevReading;
      await _db.into(_db.meterEvents).insert(MeterEventsCompanion.insert(
            contractId: contractId,
            kind: kind,
            reading: reading,
            previousReading: prevReading,
            readingDate: monthEnd,
            note: const Value('历史导入'),
          ));
      // 有基线才折算回填金额；首期无基线（prev=0 且无底数）不回填（真机回归 M8）。
      // 用量统一走 billableUsage：读数回退（换表从 0 起算）时按本期读数本身计费，
      // 不再裸差值产生负金额（F39/DESIGN.md 规则 7）。
      if (prevReading > 0 || prev?.newMeterBase != null) {
        final usage = billableUsage(reading, baseline);
        final cents = (usage * unitPriceOf(kind) * 100).round();
        if (kind == MeterKind.water) {
          waterCents = cents;
        } else {
          elecCents = cents;
        }
      }
    }

    await one(MeterKind.water, row.waterMeterReading);
    await one(MeterKind.electricity, row.elecMeterReading);
    return (waterCents, elecCents);
  }

  /// 手动补录单条（UI 直接调用，复用写入路径）
  Future<int> writeManual(int contractId, ImportRow row) =>
      writeImport(contractId, [row]);

  BillDbStatus _statusOf(ImportRow row) => switch (row.status) {
        ImportStatus.paid => BillDbStatus.paid,
        ImportStatus.pending => BillDbStatus.pending,
        ImportStatus.overdue => BillDbStatus.overdue,
      };
}

/// dayStart（避免从 billing_engine 导入非领域依赖；本地实现同口径）
DateTime dayStartOf(DateTime t) => DateTime(t.year, t.month, t.day);
