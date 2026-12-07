/// 换表登记页 —— 旧表止数 + 新表底数登记，生成带 newMeterBase 的 meter_event（原型 s-replace 还原）
///
/// 顶部 notice 说明分段口径：换表后旧表段按旧表止数计费，新表段将在录入新表读数后
/// 按新表底数为基线计算。保存走 billingRepository.recordMeterEvent(newMeterBase: ...)，
/// 账单侧由 generateBill 统一以 newMeterBase ?? previousReading 为基线（与统计口径一致）。
///
/// 一期自洽口径：本次保存只写「旧表止数 + 新表底数」一条换表事件，预览卡只展示
/// 旧表段用量；新表段待后续在「录读数」页录入新表读数后参与计费。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/palette.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../providers/providers.dart';

/// 换表登记页（/contracts/:id/meter-replace），根级全屏路由，返回用 context.pop()
class MeterReplacePage extends ConsumerStatefulWidget {
  const MeterReplacePage({super.key, required this.contractId});

  final int contractId;

  @override
  ConsumerState<MeterReplacePage> createState() => _MeterReplacePageState();
}

class _MeterReplacePageState extends ConsumerState<MeterReplacePage> {
  final _oldCtrl = TextEditingController();
  final _baseCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  /// 表型默认水表；切换时重新读取该表型的上次读数
  MeterKind _kind = MeterKind.water;
  DateTime _date = DateTime.now();

  /// 该表型全表最近一条读数（旧表段的起点）；读不到时按 0 处理
  double? _lastReading;

  /// 当期是否已录入同表型读数：是则本次保存走替换路径
  MeterEvent? _currentEvent;

  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _error;

  String get _unit => _kind == MeterKind.water ? 'm³' : 'kWh';

  @override
  void initState() {
    super.initState();
    _loadBaseline(showLoading: true);
  }

  @override
  void dispose() {
    _oldCtrl.dispose();
    _baseCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  /// 读取上次读数与「当期已录入」状态。切换表型时静默刷新，不闪整页 loading。
  Future<void> _loadBaseline({bool showLoading = false}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    try {
      final repo = ref.read(billingRepositoryProvider);
      final latest = await repo.latestMeter(widget.contractId, _kind);
      final inPeriod =
          await repo.meterInCurrentPeriod(widget.contractId, _kind);
      if (!mounted) return;
      setState(() {
        _lastReading = latest?.reading;
        _currentEvent = inPeriod;
        _loadError = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = '读取上次读数失败：$e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/contracts/${widget.contractId}');
            }
          },
        ),
        title: const Text('换表登记'),
      ),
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
              style: TextStyle(
                  fontSize: 14, color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: _loadBaseline, child: const Text('重试')),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _buildNotice(),
        const SizedBox(height: 12),
        _buildFormCard(),
        const SizedBox(height: 12),
        // 只监听两个数字输入：键入时仅重建预览卡，输入子树与焦点不受影响
        AnimatedBuilder(
          animation: Listenable.merge([_oldCtrl, _baseCtrl]),
          builder: (context, _) => _buildPreviewCard(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: TextStyle(
                fontSize: 13, color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('保存换表记录'),
        ),
        // 底部留白：内容超长时保证保存按钮不被系统手势区遮挡
        const SizedBox(height: 96),
      ],
    );
  }

  /// 原型顶部 ⚠ 警告条：说明分段计费口径
  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.badgeOrangeBg),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '⚠ 换表后旧表段按旧表止数计费，新表段将在录入新表读数后按新表底数为基线计算。',
        style: TextStyle(
          fontSize: 12.5,
          height: 1.5,
          color: appPalette(context, PaletteSlot.textPrimary),
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.card),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: appPalette(context, PaletteSlot.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('表型',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SegmentedButton<MeterKind>(
            segments: const [
              ButtonSegment(value: MeterKind.water, label: Text('💧 水表')),
              ButtonSegment(
                  value: MeterKind.electricity, label: Text('⚡ 电表')),
            ],
            selected: {_kind},
            onSelectionChanged: (selected) {
              if (selected.isEmpty || selected.first == _kind) return;
              setState(() => _kind = selected.first);
              _loadBaseline();
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _oldCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: '旧表止数（读数日当天）',
              suffixText: _unit,
              prefixIcon: const Icon(Icons.speed_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _baseCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: '新表底数',
              suffixText: _unit,
              prefixIcon: const Icon(Icons.numbers_outlined),
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: '换表日期',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              child: Text(_fmtDate(_date)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              hintText: '例如：水表老化，房东统一更换',
              prefixIcon: Icon(Icons.note_outlined),
            ),
          ),
          if (_currentEvent != null) ...[
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: appPalette(context, PaletteSlot.badgeOrangeBg),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '若本期已录读数，保存将替换该读数（原基线保持不变）',
                style: TextStyle(
                  fontSize: 11,
                  color: appPalette(context, PaletteSlot.textPrimary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 实时预览卡：旧表段用量 = 旧表止数 − 上次读数（读不到按 0）；新表段待录入
  Widget _buildPreviewCard() {
    final old = double.tryParse(_oldCtrl.text.trim());
    final base = double.tryParse(_baseCtrl.text.trim());
    final last = _lastReading ?? 0;
    final usage = old == null ? null : old - last;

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
          const Text('本期用量计算预览',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _previewRow(
            '旧表段用量',
            old == null
                ? '待输入旧表止数'
                : '${_fmt(last)} → ${_fmt(old)} = ${_fmt(usage!)} $_unit',
          ),
          const SizedBox(height: 6),
          _previewRow('新表段', '待录入新表读数'),
          const Divider(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text('合计计费用量',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              Text(
                usage == null ? '—' : '${_fmt(usage)} $_unit',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: RentBookColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '当前仅旧表段计费；新表段待录入新表读数后按底数 ${base == null ? '—' : _fmt(base)} 计算',
            style: TextStyle(
              fontSize: 12,
              color: appPalette(context, PaletteSlot.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: appPalette(context, PaletteSlot.textSecondary),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2040),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final old = double.tryParse(_oldCtrl.text.trim());
    final base = double.tryParse(_baseCtrl.text.trim());
    if (old == null || base == null || old < 0 || base < 0) {
      setState(() => _error = '请填写旧表止数与新表底数（均需 ≥ 0）');
      return;
    }

    // 先取 messenger：pop 之后当前 Scaffold 已退栈，但根 ScaffoldMessenger 仍在
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _error = null;
      _saving = true;
    });

    final note = StringBuffer('换表登记·旧表止数${_fmt(old)}·新表底数${_fmt(base)}');
    final extra = _noteCtrl.text.trim();
    if (extra.isNotEmpty) note.write('·$extra');

    try {
      await ref.read(billingRepositoryProvider).recordMeterEvent(
            contractId: widget.contractId,
            kind: _kind,
            reading: old,
            previousReading: _lastReading ?? 0,
            newMeterBase: base,
            readingDate: _date,
            note: note.toString(),
          );
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/contracts/${widget.contractId}');
      }
      messenger.showSnackBar(SnackBar(
        content: Text('换表已登记：后续录入新表读数将以底数 ${_fmt(base)} 为基线'),
      ));
    } on ArgumentError catch (e) {
      if (mounted) {
        setState(() => _error = e.message?.toString() ?? '保存失败');
      }
    } catch (e) {
      if (mounted) setState(() => _error = '保存失败：$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// 用量展示：整数不带小数，小数保留 1 位（避免浮点尾巴）
  String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  String _fmtDate(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';

  String _two(int n) => n.toString().padLeft(2, '0');
}
