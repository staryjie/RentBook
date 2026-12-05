/// 录读数页 —— 水表/电表读数录入 + 实时计费预览（原型 s-meter 还原）
///
/// M2：输入新读数 → 实时显示用量与费用 → 保存（recordMeterEvent → 重算当前账单）。
/// 读数回退（小于上期）时由仓库抛 ArgumentError，此处捕获提示。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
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
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _waterCtrl.dispose();
    _elecCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(billingRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('录读数')),
      body: FutureBuilder<(MeterEvent?, MeterEvent?)>(
        future: _load(repo),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final (water, elec) = snap.data ?? (null, null);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _MeterInputCard(
                icon: '💧',
                title: '水表（m³）',
                lastReading: water?.reading,
                unit: 'm³',
                price: _priceOf(repo, MeterKind.water),
                controller: _waterCtrl,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _MeterInputCard(
                icon: '⚡',
                title: '电表（kWh）',
                lastReading: elec?.reading,
                unit: 'kWh',
                price: _priceOf(repo, MeterKind.electricity),
                controller: _elecCtrl,
                onChanged: (_) => setState(() {}),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                      fontSize: 13, color: Color(0xFFFF3B30)),
                ),
              ],
              const SizedBox(height: 16),
              _PreviewCard(
                water: _parse(_waterCtrl.text),
                elec: _parse(_elecCtrl.text),
                lastWater: water?.reading,
                lastElec: elec?.reading,
                waterPrice: _priceOf(repo, MeterKind.water),
                elecPrice: _priceOf(repo, MeterKind.electricity),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving ? null : () => _save(repo),
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('保存并计费'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 预载价格缓存 + 最近水表/电表各一条
  Future<(MeterEvent?, MeterEvent?)> _load(BillingRepository repo) async {
    await repo.loadPrices(widget.contractId);
    final water = await repo.latestMeter(widget.contractId, MeterKind.water);
    final elec = await repo.latestMeter(widget.contractId, MeterKind.electricity);
    return (water, elec);
  }

  /// 从合同价格历史取当前单价（需先 loadPrices 预载缓存）
  double _priceOf(BillingRepository repo, MeterKind kind) {
    return repo.currentUnitPrice(widget.contractId, kind);
  }

  double? _parse(String text) {
    final v = double.tryParse(text.trim());
    return v;
  }

  Future<void> _save(BillingRepository repo) async {
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      // 快照最近读数（保存过程中不再变化）
      final lastWater = (await repo.latestMeter(widget.contractId, MeterKind.water))?.reading;
      final lastElec = (await repo.latestMeter(widget.contractId, MeterKind.electricity))?.reading;
      final water = _parse(_waterCtrl.text);
      final elec = _parse(_elecCtrl.text);
      if (water == null && elec == null) {
        setState(() => _error = '请至少填写一项读数');
        return;
      }
      if (water != null) {
        await repo.recordMeterEvent(
          contractId: widget.contractId,
          kind: MeterKind.water,
          reading: water,
          previousReading: lastWater ?? 0,
        );
      }
      if (elec != null) {
        await repo.recordMeterEvent(
          contractId: widget.contractId,
          kind: MeterKind.electricity,
          reading: elec,
          previousReading: lastElec ?? 0,
        );
      }      if (mounted) Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      setState(() => _error = e.message?.toString() ?? '录入失败');
    } catch (e) {
      setState(() => _error = '录入失败：$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// 单表输入卡
class _MeterInputCard extends StatelessWidget {
  const _MeterInputCard({
    required this.icon,
    required this.title,
    required this.lastReading,
    required this.unit,
    required this.price,
    required this.controller,
    required this.onChanged,
  });

  final String icon;
  final String title;
  final double? lastReading;
  final String unit;
  final double price;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E5EA)),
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
              if (lastReading != null)
                Text(
                  '上期 ${_fmt(lastReading!)}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF8E8E93)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              hintText: lastReading == null ? '首次录入' : '输入本期读数',
              suffixText: unit,
              prefixIcon: const Icon(Icons.speed_outlined),
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();
}

/// 实时计费预览卡
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.water,
    required this.elec,
    required this.lastWater,
    required this.lastElec,
    required this.waterPrice,
    required this.elecPrice,
  });

  final double? water;
  final double? elec;
  final double? lastWater;
  final double? lastElec;
  final double waterPrice;
  final double elecPrice;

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

    String arrow(double? last, double? now) =>
        (last != null && now != null) ? '${_fmt(last)} → ${_fmt(now)}' : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F6FF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('实时计费预览',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _row('💧 水表', arrow(lastWater, water),
              waterUsage == null ? null : '${_fmt(waterUsage)} m³'),
          _row('⚡ 电表', arrow(lastElec, elec),
              elecUsage == null ? null : '${_fmt(elecUsage)} kWh'),
          const Divider(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text('水电小计',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              Text(
                waterCost == null && elecCost == null
                    ? '—'
                    : formatCents(total),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: RentBookColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '保存后自动并入当前账单（房租 + 水电 + 固定项）',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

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
