/// 录读数页 —— 水表/电表读数录入 + 实时计费预览 + 读数拍照水印存证（原型 s-meter 还原）
///
/// M2：输入新读数 → 实时显示用量与费用 → 保存（recordMeterEvent → 重算当前账单）。
/// M4.5：每张表可拍照/相册选图 → 时间水印 + 读数水印 → 保存时随 meter_event 存档。
/// 读数回退（小于上期）时由仓库抛 ArgumentError，此处捕获提示。
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/money.dart';
import '../../core/photo_watermark_service.dart';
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
  final _picker = ImagePicker();
  final _wm = PhotoWatermarkService();
  bool _saving = false;
  String? _error;
  // 待存档照片：kind → 原始字节（保存时叠加水印并写盘）
  Uint8List? _waterPhoto;
  Uint8List? _elecPhoto;
  Uint8List? _waterPreview; // 已叠水印的预览
  Uint8List? _elecPreview;
  String? _photoError;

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
                photoPreview: _waterPreview,
                onTakePhoto: () => _pickPhoto('w', fromCamera: true),
                onPickGallery: () => _pickPhoto('w', fromCamera: false),
                onRemovePhoto: () => setState(() {
                  _waterPhoto = null;
                  _waterPreview = null;
                }),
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
                photoPreview: _elecPreview,
                onTakePhoto: () => _pickPhoto('e', fromCamera: true),
                onPickGallery: () => _pickPhoto('e', fromCamera: false),
                onRemovePhoto: () => setState(() {
                  _elecPhoto = null;
                  _elecPreview = null;
                }),
              ),
              if (_photoError != null) ...[
                const SizedBox(height: 10),
                Text(_photoError!,
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFFFF9500))),
              ],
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
        final id = await repo.recordMeterEvent(
          contractId: widget.contractId,
          kind: MeterKind.water,
          reading: water,
          previousReading: lastWater ?? 0,
        );
        await _persistPhoto(
            _waterPhoto, _waterPreview, 'w', water, id, 'm³');
      }
      if (elec != null) {
        final id = await repo.recordMeterEvent(
          contractId: widget.contractId,
          kind: MeterKind.electricity,
          reading: elec,
          previousReading: lastElec ?? 0,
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
    this.photoPreview,
    this.onTakePhoto,
    this.onPickGallery,
    this.onRemovePhoto,
  });

  final String icon;
  final String title;
  final double? lastReading;
  final String unit;
  final double price;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final Uint8List? photoPreview; // 已叠时间水印的预览
  final VoidCallback? onTakePhoto;
  final VoidCallback? onPickGallery;
  final VoidCallback? onRemovePhoto;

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
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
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
                  child: SizedBox(
                    width: double.infinity,
                    height: 132,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(preview!, fit: BoxFit.cover),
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
                        Positioned(
                          left: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('已加时间水印',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.white)),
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
