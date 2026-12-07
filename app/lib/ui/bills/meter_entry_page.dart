/// 录读数页 —— 水表/电表读数录入 + 实时计费预览 + 读数拍照水印存证（原型 s-meter 还原）
///
/// M2：输入新读数 → 实时显示用量与费用 → 保存（recordMeterEvent → 重算当前账单）。
/// M4.5：每张表可拍照/相册选图 → 时间水印 + 读数水印 → 保存时随 meter_event 存档。
/// 修正语义（2026-12-06）：同一账期内同一表型再次保存 = 替换（基线不变，旧值不参与计费）。
/// 焦点语义（2026-12-06）：数据一次性加载（initState），输入子树不因键入而重建；
/// 水表回车跳电表，电表回车收键盘。
library;

import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/money.dart';
import '../../core/photo_watermark_service.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/billing_repository.dart';
import '../../providers/providers.dart';

/// 录读数页
class MeterEntryPage extends ConsumerStatefulWidget {
  const MeterEntryPage({super.key, required this.contractId});

  final int contractId;

  @override
  ConsumerState<MeterEntryPage> createState() => _MeterEntryPageState();
}

class _MeterEntryPageState extends ConsumerState<MeterEntryPage> {
  final _waterCtrl = TextEditingController();
  final _elecCtrl = TextEditingController();
  // 独立焦点：水表回车跳电表，电表回车收键盘；字段常驻不被重建，键盘不再闪退
  final _waterFocus = FocusNode();
  final _elecFocus = FocusNode();
  final _picker = ImagePicker();
  final _wm = PhotoWatermarkService();
  late final BillingRepository _repo;
  bool _saving = false;
  String? _error;
  // 一次性加载状态（initState 后不再重建输入子树）
  bool _loading = true;
  String? _loadError;
  // 各表「计费基线」：当期已录入 → 该行 previousReading（修正模式）；
  // 当期未录入 → 全表最近一条 reading（正常模式）
  double? _waterBaseline;
  double? _elecBaseline;
  bool _waterCorrecting = false; // 当期已录入 → 本次保存为修正替换
  bool _elecCorrecting = false;
  // 待存档照片：kind → 原始字节（保存时叠加水印并写盘）
  Uint8List? _waterPhoto;
  Uint8List? _elecPhoto;
  Uint8List? _waterPreview; // 已叠水印的预览
  Uint8List? _elecPreview;
  String? _photoError;
  // 账期上下文（原型 notice 条 + 本单预览的房租/固定项口径）
  ContractRow? _contract;
  BillingPeriod? _period;
  int _fixedCents = 0;
  // F-34 实时异常对比：近 3 期真实用量均值（录入时即时提示，不等生成账单）
  double? _waterAvg3;
  double? _elecAvg3;
  // 上一期真实用量（本期 > 上期×1.15 即提示；无历史时退化为绝对阈值）
  double? _waterLastUsage;
  double? _elecLastUsage;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(billingRepositoryProvider);
    _bootstrap();
  }

  /// 一次性加载价格缓存与各表基线（不再放 build 里的 FutureBuilder——
  /// 之前每次键入触发 setState 重建 Future，输入子树被 loading 替换导致
  /// 焦点丢失、键盘收起，即「输一个数字键盘就退出」的根因）
  Future<void> _bootstrap() async {
    try {
      await _repo.loadPrices(widget.contractId);
      final latestW =
          await _repo.latestMeter(widget.contractId, MeterKind.water);
      final latestE = await _repo
          .latestMeter(widget.contractId, MeterKind.electricity);
      final periodW = await _repo.meterInCurrentPeriod(
          widget.contractId, MeterKind.water);
      final periodE = await _repo.meterInCurrentPeriod(
          widget.contractId, MeterKind.electricity);
      // 账期上下文：合同（交租日/月租）+ 当前账期 + 已启用固定项合计
      final contractRepo = ref.read(contractRepositoryProvider);
      final contract = await (ref.watch(appDatabaseProvider).select(
              ref.watch(appDatabaseProvider).contracts)
            ..where((t) => t.id.equals(widget.contractId)))
          .getSingleOrNull();
      final period = await _repo.currentPeriod(widget.contractId);
      final fees = await contractRepo.activeFees(widget.contractId);
      // F-34：近 3 期用量均值作为实时异常对比基线
      final waterAvg = await _repo.recentUsageAverage(
          widget.contractId, MeterKind.water);
      final elecAvg = await _repo.recentUsageAverage(
          widget.contractId, MeterKind.electricity);
      final waterLast = await _repo.lastUsage(widget.contractId, MeterKind.water);
      final elecLast = await _repo.lastUsage(widget.contractId, MeterKind.electricity);
      if (!mounted) return;
      setState(() {
        // 换表后基线取新表底数（newMeterBase），否则取上期读数：
        // 换表登记把旧表止数写进 reading、底数写进 newMeterBase，
        // 后续正常录新表读数必须以底数为基线，否则被仓库校验拦住且计费错误。
        _waterBaseline =
            (periodW ?? latestW)?.newMeterBase ?? periodW?.previousReading ?? latestW?.reading;
        _elecBaseline =
            (periodE ?? latestE)?.newMeterBase ?? periodE?.previousReading ?? latestE?.reading;
        _waterCorrecting = periodW != null;
        _elecCorrecting = periodE != null;
        _contract = contract;
        _period = period;
        _fixedCents = fees.fold(0, (sum, f) => sum + f.amountCents);
        _waterAvg3 = waterAvg;
        _elecAvg3 = elecAvg;
        _waterLastUsage = waterLast;
        _elecLastUsage = elecLast;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = '加载失败：$e';
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _waterCtrl.dispose();
    _elecCtrl.dispose();
    _waterFocus.dispose();
    _elecFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('录读数')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_loadError != null ? _buildLoadError() : _buildForm()),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_loadError!,
              style: const TextStyle(fontSize: 14, color: Color(0xFFFF3B30))),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _bootstrap, child: const Text('重试')),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final period = _period;
    final dueDays =
        period?.dueDate.difference(DateTime.now()).inDays;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // 原型 notice 账期条：📅 12月账期 · 11/16 ~ 12/15 · 交租日 15 · 距到期 10 天
        if (period != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: appPalette(context, PaletteSlot.chipBg),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '📅 ${period.periodStart.month}月账期 · '
              '${period.periodStart.month}/${period.periodStart.day} ~ '
              '${period.periodEnd.month}/${period.periodEnd.day}'
              '${dueDays != null && dueDays >= 0 ? ' · 距到期 $dueDays 天' : ''}',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: appPalette(context, PaletteSlot.textSecondary),
              ),
            ),
          ),
        _MeterInputCard(
          icon: '💧',
          title: '水表（m³）',
          correcting: _waterCorrecting,
          baseline: _waterBaseline,
          unit: 'm³',
          price: _priceOf(MeterKind.water),
          controller: _waterCtrl,
          focusNode: _waterFocus,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _elecFocus.requestFocus(),
          photoPreview: _waterPreview,
          onTakePhoto: () => _showPhotoInfo('w'),
          onPickGallery: () => _showPhotoInfo('w'),
          onRemovePhoto: () => setState(() {
            _waterPhoto = null;
            _waterPreview = null;
          }),
        ),
        const SizedBox(height: 12),
        _MeterInputCard(
          icon: '⚡',
          title: '电表（kWh）',
          correcting: _elecCorrecting,
          baseline: _elecBaseline,
          unit: 'kWh',
          price: _priceOf(MeterKind.electricity),
          controller: _elecCtrl,
          focusNode: _elecFocus,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _elecFocus.unfocus(),
          photoPreview: _elecPreview,
          onTakePhoto: () => _showPhotoInfo('e'),
          onPickGallery: () => _showPhotoInfo('e'),
          onRemovePhoto: () => setState(() {
            _elecPhoto = null;
            _elecPreview = null;
          }),
        ),
        if (_photoError != null) ...[
          const SizedBox(height: 10),
          Text(_photoError!,
              style:
                  const TextStyle(fontSize: 13, color: Color(0xFFFF9500))),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: const TextStyle(fontSize: 13, color: Color(0xFFFF3B30)),
          ),
        ],
        const SizedBox(height: 16),
        // 只监听两个控制器：键入时仅重建预览卡，输入子树不动，焦点绝对稳定
        AnimatedBuilder(
          animation: Listenable.merge([_waterCtrl, _elecCtrl]),
          builder: (context, _) => _PreviewCard(
            water: _parse(_waterCtrl.text),
            elec: _parse(_elecCtrl.text),
            lastWater: _waterBaseline,
            lastElec: _elecBaseline,
            waterPrice: _priceOf(MeterKind.water),
            elecPrice: _priceOf(MeterKind.electricity),
            rentCents: _contract?.monthlyRentCents,
            fixedCents: _fixedCents,
            waterAvg3: _waterAvg3,
            elecAvg3: _elecAvg3,
            waterLastUsage: _waterLastUsage,
            elecLastUsage: _elecLastUsage,
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _saving ? null : _confirmGenerate,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('生成账单'),
        ),
        const SizedBox(height: 10),
        Center(
          child: GestureDetector(
            // 原型换表引导文案：点击直达换表登记页（不再让用户自己找入口）
            onTap: () => context.go('/contracts/${widget.contractId}/meter-replace'),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: Text(
                '🔁 换了新表？点此登记底数，读数才准确 ›',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: RentBookColors.primary,
                ),
              ),
            ),
          ),
        ),
        // 底部留白：修正模式下内容超长，保存按钮会被底部 Tab 栏裁剪成
        // 不可点（accessibility 树缺失节点，需上滑才能点）——留出一屏
        // 余量保证按钮始终可点；被 Tab 栏遮挡的问题应由壳层修复
        const SizedBox(height: 96),
      ],
    );
  }

  /// 从合同价格历史取当前单价（需先 loadPrices 预载缓存）
  double _priceOf(MeterKind kind) {
    return _repo.currentUnitPrice(widget.contractId, kind);
  }

  double? _parse(String text) {
    final v = double.tryParse(text.trim());
    return v;
  }

  /// 生成账单前确认弹窗（原型 sh-gen）：分项金额 + 合计 + 提醒排程说明，
  /// 确认后才真正写库。金额口径与 _PreviewCard 完全一致。
  Future<void> _confirmGenerate() async {
    final water = _parse(_waterCtrl.text);
    final elec = _parse(_elecCtrl.text);
    final wUsage = (water != null && _waterBaseline != null && water >= _waterBaseline!)
        ? water - _waterBaseline! : null;
    final eUsage = (elec != null && _elecBaseline != null && elec >= _elecBaseline!)
        ? elec - _elecBaseline! : null;
    final wCost = wUsage == null ? null : (wUsage * _priceOf(MeterKind.water) * 100).round();
    final eCost = eUsage == null ? null : (eUsage * _priceOf(MeterKind.electricity) * 100).round();
    final rent = _contract?.monthlyRentCents;
    final utilTotal = (wCost ?? 0) + (eCost ?? 0);
    final total = rent == null
        ? (wCost == null && eCost == null ? null : utilTotal + _fixedCents)
        : rent + _fixedCents + utilTotal;
    final month = _period?.periodEnd.month ?? DateTime.now().month;
    final range = _period == null
        ? ''
        : '${_period!.periodStart.month}/${_period!.periodStart.day} ~ '
            '${_period!.periodEnd.month}/${_period!.periodEnd.day} · '
            '交租日 ${_period!.dueDate.day}';

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('生成 $month 月账单',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              if (range.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(range,
                      style: TextStyle(
                          fontSize: 12,
                          color: appPalette(context, PaletteSlot.textSecondary))),
                ),
              const SizedBox(height: 14),
              _confirmLine('🏠 基本房租', rent == null ? null : formatCents(rent)),
              _confirmLine('💧 水费', wCost == null ? null : formatCents(wCost)),
              _confirmLine('⚡ 电费', eCost == null ? null : formatCents(eCost)),
              if (_fixedCents > 0)
                _confirmLine('📌 固定项（合同）', formatCents(_fixedCents)),
              const Divider(height: 18),
              _confirmLine('本单合计',
                  total == null ? '—' : formatCents(total), bold: true),
              const SizedBox(height: 10),
              Text(
                '💡 金额取自当前录入的读数；生成后账单状态为「待交」，并自动排程提醒：'
                '提前 7/3/1 天、当天、逾期（各 09:00）。生成后可在账单详情调整。',
                style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: appPalette(context, PaletteSlot.textSecondary)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('确认生成'),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('再检查一下'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && mounted) await _save();
  }

  Widget _confirmLine(String label, String? value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
            ),
            Text(value ?? '—',
                style: TextStyle(
                    fontSize: bold ? 17 : 14,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                    color: bold
                        ? RentBookColors.primary
                        : appPalette(context, PaletteSlot.textSecondary))),
          ],
        ),
      );

  /// 拍照/相册按钮先弹水印说明（原型 sh-photo），确认后再打开相机/相册。
  Future<void> _showPhotoInfo(String kind) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('拍照 / 上传读数照片',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _confirmLine('拍摄来源', '相机（推荐）/ 相册'),
              _confirmLine('时间水印', '自动叠加拍摄时间 · 不可关闭'),
              _confirmLine('读数水印', '自动叠加当前录入读数'),
              _confirmLine('位置水印', '默认关闭（可在设置开启）'),
              _confirmLine('相册选图', '无拍摄时间时以录入时间为准'),
              const SizedBox(height: 10),
              Text(
                '💡 照片存本机沙盒并随 iCloud 备份；分享账单时可选择附带照片',
                style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: appPalette(context, PaletteSlot.textSecondary)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop('camera'),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('📷 打开相机'),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop('gallery'),
                  icon: const Icon(Icons.photo_outlined),
                  label: const Text('🖼️ 从相册选择'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null && mounted) {
      await _pickPhoto(kind, fromCamera: source == 'camera');
    }
  }

  /// 拍照/相册选图 → 立即叠加时间水印做预览（读数行在保存时才知道，暂只有时间行）
  Future<void> _pickPhoto(String kind, {required bool fromCamera}) async {
    setState(() => _photoError = null);
    try {
      final x = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final preview = _wm.overlayWatermark(
          Uint8List.fromList(bytes), DateTime.now(), null);
      setState(() {
        if (kind == 'w') {
          _waterPhoto = Uint8List.fromList(bytes);
          _waterPreview = preview;
        } else {
          _elecPhoto = Uint8List.fromList(bytes);
          _elecPreview = preview;
        }
      });
    } catch (e) {
      setState(() => _photoError = fromCamera ? '相机不可用（可改用相册选图）' : '选图失败：$e');
    }
  }

  /// 保存时：写照片文件 → attachPhoto 存档（读数行水印此时才有值）
  Future<String?> _persistPhoto(
    Uint8List? raw,
    Uint8List? previewUnused,
    String kind,
    double? reading,
    int eventId,
    String unit,
  ) async {
    if (raw == null) return null;
    final docs = await getApplicationDocumentsDirectory();
    final svc = PhotoWatermarkService(
        photosDirResolver: () => Directory('${docs.path}/photos'));
    final line = reading == null
        ? null
        : buildReadingLine(kind, reading, unit);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = await svc.saveWatermarked(
      bytes: raw,
      takenAt: DateTime.now(),
      readingLine: line,
      filename: 'm${eventId}_${kind}_$stamp.png',
    );
    await ref.read(billingRepositoryProvider).attachPhoto(
          meterEventId: eventId,
          filePath: file.path,
          takenAt: DateTime.now(),
          watermark: '{"time":true,"reading":${line != null},"location":false}',
        );
    return file.path;
  }

  /// F-10/F-11：读数低于基线时的例外选择（换表登记 / 估读录入 / 取消）
  Future<_BelowBaselineChoice?> _askBelowBaseline(
      MeterKind kind, double reading, double baseline) async {
    final unit = kind == MeterKind.water ? 'm³' : 'kWh';
    final label = kind == MeterKind.water ? '水表' : '电表';
    return showModalBottomSheet<_BelowBaselineChoice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$label读数低于上期',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('本次录入 $reading $unit，上期基线 $baseline $unit。'
                  '请确认是换了新表，还是按估读录入（估读只算本期，不影响下期基线）。',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
              const SizedBox(height: 14),
              ListTile(
                leading: const Text('🔁'),
                title: const Text('换表登记'),
                subtitle: const Text('登记新表底数，按新表读数计费'),
                onTap: () => Navigator.pop(context, _BelowBaselineChoice.replace),
              ),
              ListTile(
                leading: const Text('📊'),
                title: const Text('按估读录入'),
                subtitle: const Text('估算一个读数，仅用于本期账单'),
                onTap: () => Navigator.pop(context, _BelowBaselineChoice.estimate),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// F-10/F-11 估读：让用户输入估算读数（应 >= 基线，避免负用量）。
  /// 预填基线值；返回 null 表示取消。
  /// controller 由 sheet 自身 State 持有并在其 dispose 时释放——若在 showModalBottomSheet
  /// 返回后立即 dispose，退出动画期间 TextField 仍在树中，会报「used after being disposed」。
  Future<double?> _askEstimateReading(MeterKind kind, double baseline) async {
    final unit = kind == MeterKind.water ? 'm³' : 'kWh';
    double? confirmed;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EstimateReadingSheet(
        unit: unit,
        baseline: baseline,
        onConfirm: (value) => confirmed = value,
      ),
    );
    return ok == true ? confirmed : null;
  }

  Future<void> _save() async {
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      var water = _parse(_waterCtrl.text);
      var elec = _parse(_elecCtrl.text);
      if (water == null && elec == null) {
        setState(() => _error = '请至少填写一项读数');
        return;
      }
      var waterEstimate = false;
      var elecEstimate = false;

      // F-10/F-11：新读数 < 基线 → 弹「换表 / 估读」例外流程
      if (water != null && _waterBaseline != null && water < _waterBaseline!) {
        final choice =
            await _askBelowBaseline(MeterKind.water, water, _waterBaseline!);
        if (choice == _BelowBaselineChoice.replace) {
          if (mounted) context.push('/contracts/${widget.contractId}/meter-replace');
          return;
        }
        if (choice != _BelowBaselineChoice.estimate) return;
        final estimated = await _askEstimateReading(MeterKind.water, _waterBaseline!);
        if (estimated == null) return;
        if (estimated < _waterBaseline!) {
          setState(() => _error = '估读读数不能低于上期基线 $_waterBaseline');
          return;
        }
        water = estimated;
        waterEstimate = true;
      }
      if (elec != null && _elecBaseline != null && elec < _elecBaseline!) {
        final choice =
            await _askBelowBaseline(MeterKind.electricity, elec, _elecBaseline!);
        if (choice == _BelowBaselineChoice.replace) {
          if (mounted) context.push('/contracts/${widget.contractId}/meter-replace');
          return;
        }
        if (choice != _BelowBaselineChoice.estimate) return;
        final estimated =
            await _askEstimateReading(MeterKind.electricity, _elecBaseline!);
        if (estimated == null) return;
        if (estimated < _elecBaseline!) {
          setState(() => _error = '估读读数不能低于上期基线 $_elecBaseline');
          return;
        }
        elec = estimated;
        elecEstimate = true;
      }

      // previousReading 传「基线」：当期已有抄表时仓库走替换路径（忽略该参数，
      // 保留原基线）；当期首录时它=上期末读数，作为账期基线入库
      if (water != null) {
        final id = await _repo.recordMeterEvent(
          contractId: widget.contractId,
          kind: MeterKind.water,
          reading: water,
          previousReading: _waterBaseline ?? 0,
          isEstimate: waterEstimate,
        );
        await _persistPhoto(
            _waterPhoto, _waterPreview, 'w', water, id, 'm³');
      }
      if (elec != null) {
        final id = await _repo.recordMeterEvent(
          contractId: widget.contractId,
          kind: MeterKind.electricity,
          reading: elec,
          previousReading: _elecBaseline ?? 0,
          isEstimate: elecEstimate,
        );
        await _persistPhoto(
            _elecPhoto, _elecPreview, 'e', elec, id, 'kWh');
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      setState(() => _error = e.message?.toString() ?? '录入失败');
    } catch (e) {
      setState(() => _error = '录入失败：$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// 读数低于基线时的例外选择
enum _BelowBaselineChoice { replace, estimate }

/// 单表输入卡
class _MeterInputCard extends StatelessWidget {
  const _MeterInputCard({
    required this.icon,
    required this.title,
    required this.unit,
    required this.price,
    required this.controller,
    required this.focusNode,
    required this.textInputAction,
    required this.onSubmitted,
    this.correcting = false,
    this.baseline,
    this.photoPreview,
    this.onTakePhoto,
    this.onPickGallery,
    this.onRemovePhoto,
  });

  final String icon;
  final String title;
  final String unit;
  final double price;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputAction textInputAction;
  final ValueChanged<String> onSubmitted;
  /// 当期已录入（修正模式）：本次保存会替换当期读数，基线不变
  final bool correcting;
  /// 计费基线读数（修正模式=当期行 previousReading；正常模式=上期末读数）
  final double? baseline;
  final Uint8List? photoPreview; // 已叠时间水印的预览
  final VoidCallback? onTakePhoto;
  final VoidCallback? onPickGallery;
  final VoidCallback? onRemovePhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.card),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: correcting
                ? const Color(0xFFFFCC00)
                : appPalette(context, PaletteSlot.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              if (baseline != null)
                Text(
                  '${correcting ? '基线' : '上期'} ${_fmt(baseline!)}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF8E8E93)),
                ),
            ],
          ),
          if (correcting) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF3A2F0E),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '当期已录入，本次保存将替换读数（基线不变）',
                style: TextStyle(fontSize: 11, color: Color(0xFFFFD666)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              hintText: correcting ? '输入修正后的读数' : (baseline == null ? '首次录入' : '输入本期读数'),
              suffixText: unit,
              prefixIcon: const Icon(Icons.speed_outlined),
            ),
          ),
          const SizedBox(height: 10),
          _PhotoStrip(
            preview: photoPreview,
            onTake: onTakePhoto,
            onGallery: onPickGallery,
            onRemove: onRemovePhoto,
          ),
        ],
      ),
    );
  }

  /// 读数展示：整数不带小数，小数保留 1 位（避免浮点尾巴）
  String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
}

/// 照片条：拍照/相册/水印缩略图（原型 photo-box 还原）
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({
    required this.preview,
    required this.onTake,
    required this.onGallery,
    required this.onRemove,
  });

  final Uint8List? preview;
  final VoidCallback? onTake;
  final VoidCallback? onGallery;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: preview == null
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onTake,
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('拍照'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onGallery,
                        icon: const Icon(Icons.photo_outlined, size: 18),
                        label: const Text('相册'),
                      ),
                    ),
                  ],
                )
                : ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  // 修复：原 BoxFit.cover 按宽度铺满并裁掉上下，底部水印条被裁掉，
                  // 用户只看到 UI 标签而看不到照片内水印。改 contain + 深色底，
                  // 整张含水印照片完整可见。
                  child: Container(
                    color: Colors.black,
                    width: double.infinity,
                    height: 168,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(preview!, fit: BoxFit.contain),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: onRemove,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// 实时计费预览卡（原型：本单预览 —— 房租 + 固定项 + 水电 + 合计）
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.water,
    required this.elec,
    required this.lastWater,
    required this.lastElec,
    required this.waterPrice,
    required this.elecPrice,
    this.rentCents,
    this.fixedCents = 0,
    this.waterAvg3,
    this.elecAvg3,
    this.waterLastUsage,
    this.elecLastUsage,
  });

  final double? water;
  final double? elec;
  final double? lastWater;
  final double? lastElec;
  final double waterPrice;
  final double elecPrice;
  final int? rentCents;
  final int fixedCents;
  final double? waterAvg3; // F-34 近 3 期用水均值
  final double? elecAvg3; // F-34 近 3 期用电均值
  final double? waterLastUsage; // 上期真实用水量
  final double? elecLastUsage; // 上期真实用电量

  @override
  Widget build(BuildContext context) {
    final waterUsage = (water != null && lastWater != null && water! >= lastWater!)
        ? water! - lastWater!
        : null;
    final elecUsage = (elec != null && lastElec != null && elec! >= lastElec!)
        ? elec! - lastElec!
        : null;
    final waterCost = waterUsage != null ? (waterUsage * waterPrice * 100).round() : null;
    final elecCost = elecUsage != null ? (elecUsage * elecPrice * 100).round() : null;
    final total = (waterCost ?? 0) + (elecCost ?? 0);
    // F-34/F-35：异常提示三口径，命中任一即提示（只提示不拦截，用户二次确认后照记）：
    //   1) 近 3 期均值 ×1.5（有历史时）
    //   2) 上期用量 ×1.15（测试清单口径）
    //   3) 绝对阈值：水单月 >200 m³ / 电单月 >2000 kWh（无任何历史时的兜底）
    bool abnormal(double? usage, double? avg3, double? last, double absolute) {
      if (usage == null) return false;
      if (avg3 != null && avg3 > 0 && usage > avg3 * 1.5) return true;
      if (last != null && last > 0 && usage > last * 1.15) return true;
      return usage > absolute;
    }
    final waterAbnormal =
        abnormal(waterUsage, waterAvg3, waterLastUsage, 200);
    final elecAbnormal =
        abnormal(elecUsage, elecAvg3, elecLastUsage, 2000);

    String arrow(double? last, double? now) =>
        (last != null && now != null) ? '${_fmt(last)} → ${_fmt(now)}' : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.inputTint),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('本单预览',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          // 房租（固定成本，不随读数变化）
          _row('🏠 房租', '', rentCents == null ? '—' : formatCents(rentCents!)),
          if (fixedCents > 0)
            _row('📌 固定项', '', formatCents(fixedCents)),
          _row('💧 水表', arrow(lastWater, water),
              waterUsage == null ? null : '${_fmt(waterUsage)} m³'),
          _row('⚡ 电表', arrow(lastElec, elec),
              elecUsage == null ? null : '${_fmt(elecUsage)} kWh'),
          if (waterAbnormal || elecAbnormal) ...[
            const SizedBox(height: 6),
            Text(
              '❗ ${waterAbnormal ? '用水' : ''}${waterAbnormal && elecAbnormal ? '、' : ''}${elecAbnormal ? '用电' : ''}量明显偏高（对比历史/常规用量），请核对读数；确认无误可直接生成账单',
              style: const TextStyle(fontSize: 12, color: Color(0xFFFF9500)),
            ),
          ],
          const Divider(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text('本单合计',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              Text(
                rentCents == null
                    ? (waterCost == null && elecCost == null
                        ? '—'
                        : formatCents(total + fixedCents))
                    : formatCents(rentCents! + fixedCents + total),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: RentBookColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '水电按本次读数计费，房租与固定项按账单口径计入；生成后可在账单详情调整',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
        ],
      ),
    );
  }

  /// 用量展示：整数不带小数，小数保留 1 位（避免浮点尾巴）
  String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  Widget _row(String label, String reading, String? usage) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
                width: 64,
                child: Text(label, style: const TextStyle(fontSize: 13))),
            Expanded(
              child: Text(reading,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
            ),
            Text(usage ?? '',
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF8E8E93))),
          ],
        ),
      );
}

/// 估读输入底部弹窗（F-10/F-11）。
/// controller 由本 State 持有，随 widget 卸载才 dispose——避免调用方在
/// showModalBottomSheet 返回后立即 dispose、而退出动画期间 TextField 仍在树中导致的报错。
class _EstimateReadingSheet extends StatefulWidget {
  final String unit;
  final double baseline;
  final ValueChanged<double?> onConfirm;

  const _EstimateReadingSheet({
    required this.unit,
    required this.baseline,
    required this.onConfirm,
  });

  @override
  State<_EstimateReadingSheet> createState() => _EstimateReadingSheetState();
}

class _EstimateReadingSheetState extends State<_EstimateReadingSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.baseline.toStringAsFixed(1));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('估读本期读数',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('估算一个本期读数（${widget.unit}），仅计入本期账单；'
              '下期仍以本次估读前的真实读数为基线。',
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '估算读数（${widget.unit}）'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                widget.onConfirm(double.tryParse(_ctrl.text.trim()));
                Navigator.pop(context, true);
              },
              child: const Text('确认估读'),
            ),
          ),
        ],
      ),
    );
  }
}
