/// 历史账单导入（M7）—— 分流首屏 / CSV 导入向导 / 手动补录
///
/// 原型还原（rent_app_prototype.html）：s-import-manual 手动补录表单、
/// sh-import 分流弹窗、sh-import-csv 列映射与预览。
///
/// 流程口径（FEATURES.md F-19b）：
/// * CSV：选文件 → 列映射确认（month 缺失红字阻断）→ 预览（可写/重复/错误统计）
///   → 写入（writeImport 事务，同月已存在跳过）
/// * 手动：单条表单，月份/房租必填，水电「用量或金额」二选一，
///   用量 × 合同当前单价折算，状态默认已交（导入不计入提醒）
/// * 两个子页均为根级全屏路由（同录读数模式，不带 Tab 栏）
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../data/import_service.dart';
import '../../domain/import_models.dart';
import '../../providers/providers.dart';

// ============ 分流首屏 ============

/// 导入分流页：CSV 导入 / 手动补录 两个大卡（原型 sh-import 还原）
class ImportPage extends ConsumerWidget {
  const ImportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('导入历史账单')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ImportCard(
            icon: '📊',
            title: '从 CSV 导入',
            subtitle: '选表格文件 → 确认列映射 → 预览后写入',
            onTap: () => context.push('/import/csv'),
          ),
          const SizedBox(height: 12),
          _ImportCard(
            icon: '✍️',
            title: '手动补录一条',
            subtitle: '补记某个月的房租水电（历史月份）',
            onTap: () => context.push('/import/manual'),
          ),
          const SizedBox(height: 16),
          Text(
            '支持 2026-07 / 2026/7 / 2026年7月 三种月份写法；'
            '水电可填用量（按合同单价折算）或直接填金额。'
            '同月份已有账单的行会跳过，不会重复写入；'
            '历史补录默认不计入交租提醒。',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportCard extends StatelessWidget {
  const _ImportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Text(icon, style: const TextStyle(fontSize: 30)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: Color(0xFFC7C7CC)),
          onTap: onTap,
        ),
      );
}

// ============ CSV 导入向导 ============

/// CSV 导入三步向导：选文件 → 列映射确认 → 预览写入
class CsvImportPage extends ConsumerStatefulWidget {
  const CsvImportPage({super.key, this.injectedCsv});

  /// 测试注入：跳过 FilePicker 直接给 CSV 文本
  final String? injectedCsv;

  @override
  ConsumerState<CsvImportPage> createState() => _CsvImportPageState();
}

enum _Step { pick, map, preview, done }

class _CsvImportPageState extends ConsumerState<CsvImportPage> {
  _Step _step = _Step.pick;
  CsvParseResult? _parsed;
  Map<String, int>? _cols;
  List<ImportRow?>? _rows;
  ImportPreview? _preview;
  double _waterPrice = 5.5; // 回退单价（读不到合同价格时）
  double _elecPrice = 1.2;
  int? _contractId;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.injectedCsv != null) _consumeCsv(widget.injectedCsv!);
  }

  /// 选 CSV 文件 → 读文本 → 解析
  Future<void> _pick() async {
    setState(() { _busy = true; _error = null; });
    try {
      final picked = await FilePicker.platform
          .pickFiles(type: FileType.custom, allowedExtensions: ['csv']);
      final path = picked?.files.singleOrNull?.path;
      if (path == null) {
        setState(() => _busy = false);
        return;
      }
      // P2：GBK/ANSI 编码的 CSV 用 UTF-8 读会得到乱字节（FormatException）
      // 或乱码表头，明确提示转存 UTF-8，而不是只甩一个底层异常。
      String raw;
      try {
        raw = await File(path).readAsString();
      } on FormatException {
        setState(() {
          _error = '文件不是 UTF-8 编码：请用 Excel 另存为「CSV UTF-8(逗号分隔)」后重试';
          _busy = false;
        });
        return;
      }
      _consumeCsv(raw);
    } catch (e) {
      setState(() { _error = '读取文件失败：$e'; _busy = false; });
    }
  }

  /// 解析 CSV 并准备列映射（month 缺失时阻断）
  void _consumeCsv(String raw) {
    final svc = ref.read(importServiceProvider);
    final parsed = svc.parseCsv(raw);
    if (parsed.headers.isEmpty || parsed.rows.isEmpty) {
      setState(() { _error = '文件里没有识别到表头或数据行'; _busy = false; });
      return;
    }
    final cols = ImportService.mapHeaders(parsed.headers);
    if (cols['month'] == null) {
      setState(() {
        _parsed = parsed;
        _cols = cols;
        _step = _Step.map;
        _error = '表头里找不到「月份」列（支持：月份/账单月份/月），请修改表头后重试';
        _busy = false;
      });
      return;
    }
    setState(() { _parsed = parsed; _cols = cols; _step = _Step.map; _busy = false; });
  }

  /// 列映射确认 → 生成行 + 预览
  Future<void> _toPreview() async {
    final svc = ref.read(importServiceProvider);
    setState(() { _busy = true; _error = null; });
    try {
      // 单合同场景：取第一个进行中合同的单价做折算（无则用默认价）
      // 仅进行中合同参与导入（已结束合同不参与，防孤儿/错位账单）
      final db = ref.read(appDatabaseProvider);
      final contracts = await (db.select(db.contracts)
            ..where((t) => t.status.equalsValue(ContractDbStatus.active)))
          .get();
      // P2 #14：预览单价与写入侧（_writeMeterEvents.unitPriceOf）统一为
      // 「账期月末生效价，无则取最早一条」，不再取最新价——调价历史行预览金额
      // 才不会与实际写入金额对不上。
      List<PriceHistoryData>? contractPrices;
      for (final c in contracts) {
        final ph = await (db.select(db.priceHistory)
              ..where((t) => t.contractId.equals(c.id)))
            .get();
        if (ph.isNotEmpty) {
          final sorted = [...ph]
            ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
          _contractId ??= c.id; // 真机 bug：此处必须回填合同 id，否则写入步空指针
          contractPrices = sorted;
          _waterPrice = sorted.last.waterUnitPrice;
          _elecPrice = sorted.last.elecUnitPrice;
          break;
        }
      }
      // 每行按其月份取生效价（effectiveFrom <= 月末的最近一条，无则最早）
      (double, double) priceForMonth(DateTime month) {
        final prices = contractPrices;
        if (prices == null || prices.isEmpty) {
          return (_waterPrice, _elecPrice);
        }
        final monthEnd = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
        final effective = prices
            .where((p) => !p.effectiveFrom.isAfter(monthEnd))
            .toList();
        final picked = effective.isNotEmpty ? effective.last : prices.first;
        return (picked.waterUnitPrice, picked.elecUnitPrice);
      }
      final rows = <ImportRow?>[];
      for (var i = 0; i < _parsed!.rows.length; i++) {
        final cells = _parsed!.rows[i];
        final monthIdx = _cols!['month'];
        final rowMonth = monthIdx != null && monthIdx < cells.length
            ? parseImportMonth(cells[monthIdx])
            : null;
        final (rowWaterPrice, rowElecPrice) =
            rowMonth == null ? (_waterPrice, _elecPrice) : priceForMonth(rowMonth);
        rows.add(svc.rowFromCsvRow(
          cols: _cols!,
          cells: cells,
          sourceLine: i < _parsed!.sourceLines.length
              ? _parsed!.sourceLines[i]
              : i + 2, // 1-based 物理行号（含表头/空行/引号内换行偏移）
          waterPrice: rowWaterPrice,
          elecPrice: rowElecPrice,
        ));
      }
      final keys = _contractId == null
          ? <String>{}
          : await svc.existingMonthKeys(_contractId!);
      final preview = previewImport(rows: rows, existingMonthKeys: keys);
      setState(() { _rows = rows; _preview = preview; _step = _Step.preview; _busy = false; });
    } catch (e) {
      setState(() { _error = '解析失败：$e'; _busy = false; });
    }
  }

  /// 预览通过 → 写入
  Future<void> _write() async {
    // 无合同时禁止写入（真机回归 bug：无合同点导入，null 断言静默失败）
    if (_contractId == null) {
      setState(() {
        _error = '未找到合同：请先在「合同」页创建合同，再导入历史账单';
        _step = _Step.map;
      });
      return;
    }
    final svc = ref.read(importServiceProvider);
    // 过滤三类不可写行：校验失败（checks 里 row=null）、库中已有月、批内同月第二条。
    // 批内去重必须在这里做——writeImport 的 seenMonths 是最后防线，UI 也应只传第一条，
    // 否则预览说「只导入第一条」而实际 written 计数与展示不一致。
    final seen = <String>{};
    final writable = <ImportRow>[];
    for (final row in _rows!.whereType<ImportRow>()) {
      final key = monthKey(row.month);
      if (_preview!.duplicateMonths.contains(key)) continue;
      if (!seen.add(key)) continue; // 批内同月：只保留第一条
      writable.add(row);
    }
    setState(() { _busy = true; });
    try {
      final written = await svc.writeImport(_contractId!, writable);
      setState(() { _step = _Step.done; _busy = false; _written = written; });
    } catch (e) {
      setState(() { _error = '写入失败：$e'; _busy = false; });
    }
  }

  int _written = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('从 CSV 导入')),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    switch (_step) {
      case _Step.pick:
        return _buildPick();
      case _Step.map:
        return _buildMap();
      case _Step.preview:
        return _buildPreview();
      case _Step.done:
        return _buildDone();
    }
  }

  Widget _buildPick() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📁', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 16),
              const Text('选择账单 CSV 文件',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(
                '第一行是表头：月份、房租、水费、电费、固定费用、状态、备注\n'
                '（列顺序不限，可只提供部分列）',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.6),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _busy ? null : _pick,
                icon: const Icon(Icons.file_open),
                label: const Text('选择文件'),
              ),
            ],
          ),
        ),
      );

  Widget _buildMap() {
    final cols = _cols!;
    final names = <String, String>{
      'month': '月份（必填）',
      'rent': '房租（必填）',
      'waterUsage': '水用量',
      'waterFee': '水费',
      'waterMeterReading': '水表读数（可选，生成水电趋势）',
      'elecUsage': '电用量',
      'elecFee': '电费',
      'elecMeterReading': '电表读数（可选，生成水电趋势）',
      'fixed': '固定费用',
      'status': '状态',
      'note': '备注',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_error != null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF3A1717),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(_error!, style: const TextStyle(color: Color(0xFFFF6961), fontSize: 13)),
          ),
        const Text('列映射确认', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...names.entries.map((e) {
          final idx = cols[e.key];
          final header = idx == null ? '未识别' : _parsed!.headers[idx];
          final missing = (e.key == 'month' || e.key == 'rent') && idx == null;
          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: Icon(
              idx == null ? Icons.remove_circle_outline : Icons.check_circle,
              color: missing ? const Color(0xFFC62A2A) : RentBookColors.green,
              size: 20,
            ),
            title: Text(e.value, style: const TextStyle(fontSize: 14)),
            subtitle: Text('表头：$header',
                style: TextStyle(
                  fontSize: 12,
                  color: idx == null ? const Color(0xFFC62A2A) : Colors.grey.shade600,
                )),
          );
        }),
        const SizedBox(height: 8),
        // P2：列出被多个语义列同时命中的表头（如「网费说明」同时命中固定费与备注），
        // 首命中会占用该列，另一列会静默变 0——明确提示让用户改表头。
        () {
          final usage = <int, List<String>>{};
          names.forEach((key, label) {
            final idx = cols[key];
            if (idx != null) usage.putIfAbsent(idx, () => []).add(label);
          });
          final dup = usage.entries.where((e) => e.value.length > 1).toList();
          if (dup.isEmpty) return const SizedBox.shrink();
          return Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF3A2A17),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '以下表头被多列同时识别，仅第一项生效：${dup.map((e) => "${_parsed!.headers[e.key]} → ${e.value.join("、")}").join("；")}。如需分列请改表头。',
              style: const TextStyle(color: Color(0xFFFFD479), fontSize: 12),
            ),
          );
        }(),
        // P2：列出完全未被识别的表头，防止「电网费」之类列名被静默丢弃。
        () {
          final used = cols.values.toSet();
          final unknown = <String>[];
          for (var i = 0; i < _parsed!.headers.length; i++) {
            if (!used.contains(i) && _parsed!.headers[i].isNotEmpty) {
              unknown.add(_parsed!.headers[i]);
            }
          }
          if (unknown.isEmpty) return const SizedBox.shrink();
          return Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('未识别的表头（将忽略）：${unknown.join("、")}',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          );
        }(),
        Text(
          '共 ${_parsed!.rows.length} 行数据；用量列按各行账期生效价折算'
          '（当前合同价：水 $_waterPrice 元/m³ · 电 $_elecPrice 元/kWh）',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildPreview() {
    final p = _preview!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_error != null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF3A1717),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(_error!, style: const TextStyle(color: Color(0xFFFF6961), fontSize: 13)),
          ),
        Row(
          children: [
            _statChip('可写入', p.writable, RentBookColors.green),
            const SizedBox(width: 8),
            _statChip('重复跳过', p.duplicates, RentBookColors.elec),
            const SizedBox(width: 8),
            _statChip('错误', p.errors, const Color(0xFFC62A2A)),
          ],
        ),
        const SizedBox(height: 12),
        ...p.checks.asMap().entries.map((e) {
          final c = e.value;
          final row = c.row;
          final color = !c.ok
              ? const Color(0xFFC62A2A)
              : c.hasWarning
                  ? RentBookColors.elec
                  : RentBookColors.green;
          final icon = !c.ok ? '✗' : (c.hasWarning ? '⚠' : '✓');
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(icon, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          row == null
                              ? '第 ${e.key + 2} 行：无法解析'
                              : '${monthKey(row.month)} · 房租 ${formatCents(row.rentCents)}'
                                  ' · 水电 ${formatCents((row.waterCents ?? 0) + (row.elecCents ?? 0))}'
                                  ' · 合计 ${formatCents(row.totalCents)}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  if (c.issues.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    ...c.issues.map((i) => Padding(
                          padding: const EdgeInsets.only(left: 20, top: 2),
                          child: Text(i.message,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: i.severity == ImportSeverity.error
                                      ? const Color(0xFFC62A2A)
                                      : RentBookColors.elec)),
                        )),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDone() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('✅', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text('成功导入 $_written 条历史账单',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('可在「统计」页查看完整历史趋势',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        ),
      );

  Widget _statChip(String label, int n, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text('$label $n',
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget? _buildBottomBar() {
    if (_step == _Step.pick || _step == _Step.done) return null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton(
          onPressed: _busy ? null : (_step == _Step.map ? _toPreview : _write),
          child: Text(_step == _Step.map
              ? '下一步：预览'
              : '导入 ${_preview?.writable ?? 0} 条'),
        ),
      ),
    );
  }
}

// ============ 手动补录 ============

/// 手动补录单条历史账单（原型 s-import-manual 还原）
class ManualEntryPage extends ConsumerStatefulWidget {
  const ManualEntryPage({super.key, this.injectedDb});

  /// 测试注入：跳过 provider 覆盖直接给库（一般用 ProviderScope overrides 即可）
  final dynamic injectedDb;

  @override
  ConsumerState<ManualEntryPage> createState() => _ManualEntryPageState();
}

class _ManualEntryPageState extends ConsumerState<ManualEntryPage> {
  final _monthCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  final _wUsageCtrl = TextEditingController();
  final _wFeeCtrl = TextEditingController();
  final _eUsageCtrl = TextEditingController();
  final _eFeeCtrl = TextEditingController();
  final _wReadingCtrl = TextEditingController();
  final _eReadingCtrl = TextEditingController();
  final _fixedCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  ImportStatus _status = ImportStatus.paid;
  String? _error;
  bool _busy = false;
  double _waterPrice = 5.5;
  double _elecPrice = 1.2;
  int? _contractId;

  @override
  void initState() {
    super.initState();
    _loadPrice();
  }

  /// 取第一个进行中合同的当前单价（无合同/无价格史用默认价并提示）
  Future<void> _loadPrice() async {
    final db = ref.read(appDatabaseProvider);
    final contracts = await db.select(db.contracts).get();
    for (final c in contracts) {
      final ph = await (db.select(db.priceHistory)
            ..where((t) => t.contractId.equals(c.id)))
          .get();
      if (ph.isNotEmpty) {
        final latest = ph
            .reduce((a, b) => a.effectiveFrom.isAfter(b.effectiveFrom) ? a : b);
        if (!mounted) return;
        setState(() {
          _contractId = c.id;
          _waterPrice = latest.waterUnitPrice;
          _elecPrice = latest.elecUnitPrice;
        });
        return;
      }
    }
  }

  /// 实时合计（用量有值且金额为空 → 按单价折算）
  int get _estimateTotal {
    final rent = parseImportAmount(_rentCtrl.text) ?? 0;
    // P2：与 _save 同口径——金额非空且可解析（支持小数/千分位）就用它，
    // 否则按用量×单价折算。原用 int.tryParse 会把 "2600.5" 判为无效而漏算。
    int? feeFrom(String feeText, String usageText, double price) {
      if (feeText.trim().isNotEmpty) {
        final parsed = parseImportAmount(feeText);
        if (parsed != null) return parsed;
      }
      return _calcFromUsage(usageText, price);
    }
    final wFee = feeFrom(_wFeeCtrl.text, _wUsageCtrl.text, _waterPrice);
    final eFee = feeFrom(_eFeeCtrl.text, _eUsageCtrl.text, _elecPrice);
    final fixed = parseImportAmount(_fixedCtrl.text) ?? 0;
    return rent + (wFee ?? 0) + (eFee ?? 0) + fixed;
  }

  int? _calcFromUsage(String usageText, double price) {
    final u = parseImportUsage(usageText);
    if (u == null || u <= 0) return null;
    return (u * price * 100).round();
  }

  Future<void> _save() async {
    setState(() { _error = null; });
    final month = parseImportMonth(_monthCtrl.text);
    if (month == null) {
      setState(() => _error = '月份格式不对（示例：2026-07 / 2026年7月）');
      return;
    }
    final rent = parseImportAmount(_rentCtrl.text);
    if (rent == null || rent <= 0) {
      setState(() => _error = '房租必须大于 0');
      return;
    }
    final wUsage = parseImportUsage(_wUsageCtrl.text);
    final wFee = _wFeeCtrl.text.trim().isEmpty
        ? (wUsage == null ? null : (wUsage * _waterPrice * 100).round())
        : parseImportAmount(_wFeeCtrl.text);
    final eUsage = parseImportUsage(_eUsageCtrl.text);
    final eFee = _eFeeCtrl.text.trim().isEmpty
        ? (eUsage == null ? null : (eUsage * _elecPrice * 100).round())
        : parseImportAmount(_eFeeCtrl.text);
    if (wUsage == null && wFee == null && _wUsageCtrl.text.trim().isNotEmpty) {
      setState(() => _error = '水用量/水费有一项填了但解析失败');
      return;
    }
    if (eUsage == null && eFee == null && _eUsageCtrl.text.trim().isNotEmpty) {
      setState(() => _error = '电用量/电费有一项填了但解析失败');
      return;
    }
    final row = ImportRow(
      month: month,
      rentCents: rent,
      waterUsage: wUsage,
      waterCents: wFee,
      elecUsage: eUsage,
      elecCents: eFee,
      waterMeterReading:
          parseImportUsage(_wReadingCtrl.text) // 负数/非法返回 null → 留空
          ,
      elecMeterReading: parseImportUsage(_eReadingCtrl.text),
      fixedCents: parseImportAmount(_fixedCtrl.text) ?? 0,
      status: _status,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );
    if (_contractId == null) {
      setState(() {
        _error = '未找到进行中的合同：请先在「合同」页创建合同，再补录账单';
      });
      return;
    }
    setState(() => _busy = true);
    try {
      final svc = ref.read(importServiceProvider);
      final written = await svc.writeManual(_contractId!, row);
      if (!mounted) return;
      if (written == 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('该月份已有账单，未重复写入')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('已补录 ${monthKey(month)} · 合计 ${formatCents(row.totalCents)}')));
      }
      Navigator.of(context).pop();
    } catch (e) {
      setState(() { _error = '保存失败：$e'; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('手动补录')),
      body: Form(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(_monthCtrl, '月份（如 2026-07）', keyboardType: TextInputType.text),
            const SizedBox(height: 12),
            _field(_rentCtrl, '房租（元）', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 12),
            _pairRow(
              '💧 水费',
              _wUsageCtrl,
              '用量 m³',
              _wFeeCtrl,
              '金额 ¥',
            ),
            const SizedBox(height: 12),
            _pairRow(
              '⚡ 电费',
              _eUsageCtrl,
              '用量 kWh',
              _eFeeCtrl,
              '金额 ¥',
            ),
            const SizedBox(height: 12),
            _pairRow(
              '🛠 抄表读数（可选）',
              _wReadingCtrl,
              '水表读数',
              _eReadingCtrl,
              '电表读数',
              orLabel: '',
            ),
            const SizedBox(height: 4),
            Text('填读数可生成水电趋势折线图；留空则只记账单',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
            const SizedBox(height: 12),
            _field(_fixedCtrl, '固定费用（元，可空）', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 12),
            // 状态 chips（默认已交）
            Row(
              children: [
                const Text('状态', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 12),
                ...ImportStatus.values.map((s) {
                  final label = switch (s) {
                    ImportStatus.paid => '已交',
                    ImportStatus.pending => '待交',
                    ImportStatus.overdue => '逾期',
                  };
                  final selected = _status == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                  );
                }),
              ],
            ),
            const SizedBox(height: 12),
            _field(_noteCtrl, '备注（可空）', maxLines: 2),
            const SizedBox(height: 16),
            if (_contractId == null)
              Text('未找到进行中合同——补录会按默认单价折算（水 $_waterPrice / 电 $_elecPrice）',
                  style: const TextStyle(fontSize: 12, color: Color(0xFFFF6961)))
            else
              Text('按合同当前单价折算：水 $_waterPrice 元/m³ · 电 $_elecPrice 元/kWh',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Color(0xFFFF6961), fontSize: 13)),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('本单合计',
                      style: TextStyle(fontSize: 14, color: Color(0xFF8E8E93))),
                  Text(formatCents(_estimateTotal),
                      key: const ValueKey('manual-total'),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: RentBookColors.primary)),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton(
                key: const ValueKey('manual-save'),
                onPressed: _busy ? null : _save,
                child: const Text('保存到该月'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label,
      {TextInputType? keyboardType, int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() {}),
    );
  }

  /// 「用量 或 金额」双列行（原型：水表卡 + 电表卡并列布局）
  ///
  /// [orLabel] 为空时不显示分隔词（读数行用：两框并列而非二选一）。
  Widget _pairRow(String title, TextEditingController usageCtrl,
      String usageLabel, TextEditingController feeCtrl, String feeLabel,
      {String orLabel = '或'}) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: usageCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(hintText: usageLabel),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (orLabel.isNotEmpty) const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('或', style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                ),
                Expanded(
                  child: TextField(
                    controller: feeCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(hintText: feeLabel),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
