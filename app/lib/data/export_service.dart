/// 导出与备份服务 —— CSV 导出 / 月账单分享 / JSON 全量备份与恢复（M6）
///
/// * CSV：UTF-8 + BOM 写入临时目录，share_plus 分享（Excel 中文兼容）
/// * 月账单文本：纯文本，share_plus 分享
/// * JSON 备份：12 表全量（读数照片等文件不打包，仅记录路径），date 存 ISO8601
/// * 恢复：校验 app=RentBook + version<=当前 schemaVersion → 事务内清库重灌
///   （恢复是覆盖式操作，UI 层需二次确认）
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'app_database.dart';
import 'billing_repository.dart' show BillView;
import '../domain/export_builder.dart';

// 注：_$AppDatabase 等生成类定义在 app_database.g.dart（app_database.dart 的 part），
// import 'app_database.dart' 即可引用；AppDatabase 继承它，表访问器直接可用。

/// 导出/备份服务
class ExportService {
  ExportService(this._db, {String? Function()? tempDirResolver})
      : _tempDirResolver = tempDirResolver;

  final AppDatabase _db;

  /// 测试注入：绕过 path_provider 平台通道；null 时走真实临时目录
  final String? Function()? _tempDirResolver;

  // ============ CSV 导出 ============

  /// 按可选范围导出账单 → CSV 文件（UTF-8 BOM），返回文件路径
  ///
  /// * [contractId]：仅导出指定合同的账单
  /// * [year]：仅导出账期开始时间落在该自然年的账单
  /// * 两者均不传时保持原行为：全量导出
  Future<String> exportBillsCsv({int? contractId, int? year}) async {
    final rows = await _collectBillEntries(contractId: contractId, year: year);
    final csv = buildBillsCsv(rows);
    return _writeTemp('rentbook_bills', '.csv',
        utf8.encode('\uFEFF$csv')); // BOM + UTF-8
  }

  /// 汇总账单行（联账期与合同标题；金额分原样，展示层转换）
  Future<List<BillCsvEntry>> _collectBillEntries({
    int? contractId,
    int? year,
  }) async {
    final query = _db.select(_db.bills).join([
      innerJoin(_db.billingPeriods,
          _db.billingPeriods.id.equalsExp(_db.bills.periodId)),
      innerJoin(_db.contracts, _db.contracts.id.equalsExp(_db.bills.contractId)),
    ]);
    // 合同过滤：只保留指定合同的账单
    if (contractId != null) {
      query.where(_db.bills.contractId.equals(contractId));
    }
    // 年份过滤：账期开始时间落在 [year, year + 1) 区间内
    if (year != null) {
      query.where(_db.billingPeriods.periodStart
              .isBiggerOrEqualValue(DateTime(year)) &
          _db.billingPeriods.periodStart
              .isSmallerThanValue(DateTime(year + 1)));
    }
    query.orderBy([OrderingTerm.asc(_db.billingPeriods.dueDate)]);
    final rows = await query.get();
    return rows.map((r) {
      final bill = r.readTable(_db.bills);
      final period = r.readTable(_db.billingPeriods);
      final contract = r.readTable(_db.contracts);
      return (
        id: bill.id,
        contractTitle: contract.title,
        periodStart: period.periodStart,
        periodEnd: period.periodEnd,
        dueDate: period.dueDate,
        rentCents: bill.rentCents,
        waterCents: bill.waterCents,
        elecCents: bill.elecCents,
        fixedCents: bill.fixedCents,
        adjustCents: bill.adjustCents,
        totalCents: bill.totalCents,
        statusLabel: bill.status.name,
        payMethod: bill.payMethod,
        paidAt: bill.paidAt,
        note: bill.note,
      );
    }).toList();
  }

  // ============ 月账单分享 ============

  /// 单期账单 → 分享文本
  Future<String> monthlyBillText(BillView view,
      {List<SplitLine> splits = const []}) async {
    final meters = await _db.billMetersForText(view);
    final lines = <({String label, double usage, String unit, double unitPrice, int cents})>[];
    for (final m in meters) {
      final isWater = m.kind == MeterKind.water;
      final unitPrice = await _unitPriceAt(view.bill.contractId, m.kind,
          isWater ? view.periodStart : view.periodStart);
      lines.add((
        label: isWater ? '💧 水费' : '⚡ 电费',
        usage: m.reading - m.previousReading,
        unit: isWater ? 'm³' : 'kWh',
        unitPrice: unitPrice,
        cents: isWater ? view.bill.waterCents : view.bill.elecCents,
      ));
    }
    return buildMonthlyBillText((
      contractTitle: view.contractTitle,
      periodStart: view.periodStart,
      periodEnd: view.periodEnd,
      dueDate: view.dueDate,
      rentCents: view.bill.rentCents,
      waterCents: view.bill.waterCents,
      elecCents: view.bill.elecCents,
      fixedCents: view.bill.fixedCents,
      adjustCents: view.bill.adjustCents,
      totalCents: view.bill.totalCents,
      statusLabel: view.displayStatus.name,
      meterLines: lines,
      splits: splits,
      note: view.bill.note,
    ));
  }

  /// 账期起点日生效的单价（元/单位；无价格史返回 0）
  Future<double> _unitPriceAt(int contractId, MeterKind kind, DateTime at) async {
    final rows = await (_db.select(_db.priceHistory)
          ..where((t) => t.contractId.equals(contractId)))
        .get();
    PriceHistoryData? best;
    for (final r in rows) {
      if (!r.effectiveFrom.isAfter(at)) {
        if (best == null || r.effectiveFrom.isAfter(best.effectiveFrom)) best = r;
      }
    }
    if (best == null) return 0;
    return kind == MeterKind.water ? best.waterUnitPrice : best.elecUnitPrice;
  }

  /// 分享任意文本（系统分享面板）
  Future<void> shareText(String text, {String subject = 'RentBook 月账单'}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  /// 分享文件（CSV 等）
  Future<void> shareFile(String path, {String? subject}) async {
    await SharePlus.instance
        .share(ShareParams(files: [XFile(path)], subject: subject));
  }

  // ============ JSON 全量备份 ============

  /// 12 表全量 → JSON 文件，返回路径
  Future<String> exportBackup() async {
    final tables = <String, List<Map<String, Object?>>>{};
    Future<void> dump(TableInfo table, String name) async {
      final rows = await table.select().get();
      tables[name] = [
        for (final r in rows) Map<String, Object?>.from(r.toJson()),
      ];
    }

    await dump(_db.contracts, 'contracts');
    await dump(_db.priceHistory, 'price_history');
    await dump(_db.fixedFees, 'fixed_fees');
    await dump(_db.roommates, 'roommates');
    await dump(_db.splitRules, 'split_rules');
    await dump(_db.meterEvents, 'meter_events');
    await dump(_db.meterPhotos, 'meter_photos');
    await dump(_db.billingPeriods, 'billing_periods');
    await dump(_db.bills, 'bills');
    await dump(_db.billSplits, 'bill_splits');
    await dump(_db.attachments, 'attachments');
    await dump(_db.appSettings, 'app_settings');

    final payload = BackupPayload(
      schemaVersion: _db.schemaVersion,
      exportedAt: DateTime.now(),
      tables: tables,
    );
    final json = const JsonEncoder.withIndent('  ').convert(payload.toJson());
    final stamp = DateTime.now()
        .toString()
        .substring(0, 19)
        .replaceAll(':', '-')
        .replaceAll(' ', '_');
    // JSON 备份不写 BOM（writeAsString UTF-8 即可；BOM 会让 jsonDecode 报 Unexpected character）
    return _writeTemp('rentbook_backup_$stamp', '.json', utf8.encode(json));
  }

  /// 从 JSON 备份恢复（覆盖式：事务内清空全部业务表再按 id 重灌）
  ///
  /// 校验失败（非 RentBook 备份 / 版本高于当前）抛 [FormatException]。
  Future<void> restoreBackup(String jsonStr) async {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonStr);
    } on FormatException catch (e) {
      throw FormatException('备份文件不是有效的 JSON：${e.message}');
    }
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'RentBook') {
      throw const FormatException('不是 RentBook 的备份文件');
    }
    final version = decoded['version'];
    if (version is! int || version > _db.schemaVersion) {
      throw FormatException('备份版本 $version 高于当前支持的 ${_db.schemaVersion}');
    }

    final tables = (decoded['tables'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, (v as List).cast<Map<String, dynamic>>())) ??
        <String, List<Map<String, dynamic>>>{};

    await _db.transaction(() async {
      // 子表先删（外键依赖倒序）
      for (final name in [
        'bill_splits', 'bills', 'billing_periods', 'meter_photos',
        'meter_events', 'split_rules', 'roommates', 'fixed_fees',
        'price_history', 'attachments', 'contracts', 'app_settings',
      ]) {
        final t = _tableByName(name);
        if (t != null) await t.deleteAll();
      }
      // 父表先灌（保持 id 主键）
      for (final name in [
        'contracts', 'price_history', 'fixed_fees', 'roommates',
        'split_rules', 'meter_events', 'meter_photos', 'billing_periods',
        'bills', 'bill_splits', 'attachments', 'app_settings',
      ]) {
        final t = _tableByName(name);
        final rows = tables[name];
        if (t == null || rows == null || rows.isEmpty) continue;
        for (final row in rows) {
          // toJson 输出 dart 字段名（camelCase），而 columnsByName 的键是 SQL 名
          // （snake_case）——先做 camel→snake 转换再查列对象，避免整行被跳过。
          final data = <String, Object?>{};
          for (final entry in row.entries) {
            final col = t.columnsByName[_camelToSnake(entry.key)];
            if (col == null) continue; // 未知键跳过（前向兼容）
            var v = entry.value;
            if (col.type == DriftSqlType.dateTime) {
              // drift 数据库存 unix 秒；toJson 序列化成毫秒 int（或 ISO 字符串），
              // 恢复必须按数据库通路统一转回秒，否则读回年份错乱（58008 年）。
              if (v is int && v > 100000000000) {
                v = DateTime.fromMillisecondsSinceEpoch(v);
              } else if (v is String) {
                v = DateTime.parse(v);
              }
              if (v is DateTime) v = v.millisecondsSinceEpoch ~/ 1000;
            }
            data[col.name] = _coerce(v);
          }
          if (data.isEmpty) continue;
          await _db.customInsert(
            'INSERT OR REPLACE INTO "${t.entityName}" '
            '(${data.keys.map((c) => '"$c"').join(',')}) '
            'VALUES (${List.filled(data.length, '?').join(',')})',
            variables: [for (final v in data.values) Variable(v)],
          );
        }
      }
    });
  }

  /// 表名 → TableInfo（恢复用）
  TableInfo? _tableByName(String name) => switch (name) {
        'contracts' => _db.contracts,
        'price_history' => _db.priceHistory,
        'fixed_fees' => _db.fixedFees,
        'roommates' => _db.roommates,
        'split_rules' => _db.splitRules,
        'meter_events' => _db.meterEvents,
        'meter_photos' => _db.meterPhotos,
        'billing_periods' => _db.billingPeriods,
        'bills' => _db.bills,
        'bill_splits' => _db.billSplits,
        'attachments' => _db.attachments,
        'app_settings' => _db.appSettings,
        _ => null,
      };

  /// dart 字段名（camelCase）→ SQL 列名（snake_case）
  ///
  /// drift 的 [TableInfo.columnsByName] 以 `$name`（SQL 名）为键，
  /// 而 `row.toJson()` 输出 dart 字段名，两者需此转换对接。
  String _camelToSnake(String s) => s
      .replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

  /// JSON 值 → drift 可绑定值
  Object? _coerce(Object? v) {
    if (v is bool) return v ? 1 : 0;
    return v;
  }

  // ============ 临时文件 ============

  /// 写入临时目录（分享后由系统回收），返回绝对路径
  Future<String> _writeTemp(String base, String ext, List<int> bytes) async {
    final path = _tempDirResolver?.call();
    final dirPath = path ??
        (await getTemporaryDirectory()).path; // 测试注入优先，否则走平台通道
    final stamp = DateTime.now()
        .toString()
        .substring(0, 19)
        .replaceAll(':', '-')
        .replaceAll(' ', '_');
    final file = File('$dirPath/${base}_$stamp$ext');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

extension on AppDatabase {
  /// 账单对应的抄表（分享文本用；与 billMeters 同口径但无需 BillView 联表类型）
  Future<List<MeterEvent>> billMetersForText(BillView view) {
    return (select(meterEvents)
          ..where((t) =>
              t.contractId.equals(view.bill.contractId) &
              t.readingDate.isBetweenValues(view.periodStart, view.periodEnd))
          ..orderBy([(t) => OrderingTerm.asc(t.kind)]))
        .get();
  }
}
