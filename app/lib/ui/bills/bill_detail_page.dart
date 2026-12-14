/// 账单详情页 —— 明细卡 + 抄表记录 + 操作（原型 s-bill 还原）
///
/// M2：明细四行（房租/水费/电费/固定项）+ 调整行；操作=标记已交（弹窗）、
/// 手动调整（弹窗）。状态徽章与列表同源。
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/money.dart';
import '../../core/notification_service.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/billing_repository.dart';
import '../../data/export_service.dart';
import '../../domain/billing_engine.dart' show billableUsage;
import '../../providers/providers.dart';

/// 账单详情
class BillDetailPage extends ConsumerStatefulWidget {
  const BillDetailPage({super.key, required this.billId});

  final int billId;

  @override
  ConsumerState<BillDetailPage> createState() => _BillDetailPageState();
}

class _BillDetailPageState extends ConsumerState<BillDetailPage> {
  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(billingRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('账单详情')),
      body: FutureBuilder<BillView?>(
        future: repo.getBillView(widget.billId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final view = snap.data;
          if (view == null) {
            return const Center(child: Text('账单不存在'));
          }
          return FutureBuilder<List<MeterEvent>>(
            future: repo.billMeters(view),
            builder: (context, metersSnap) {
              final meters = metersSnap.data ?? const <MeterEvent>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _SummaryCard(view: view),
                  const SizedBox(height: 12),
                  _DetailCard(view: view, repo: repo, meters: meters),
                  const SizedBox(height: 12),
                  _ProofCard(view: view),
                  const SizedBox(height: 12),
                  _MeterCard(meters: meters),
                  const SizedBox(height: 12),
                  _SplitCard(view: view),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.ios_share, size: 18),
                    label: const Text('分享月账单'),
                    onPressed: () => _shareMonthly(context, view),
                  ),
                  const SizedBox(height: 10),
                  if (view.bill.status != BillDbStatus.paid) ...[
                    FilledButton(
                      onPressed: () => _showPaySheet(context, view),
                      child: const Text('✅ 标记已交'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => context
                          .push('/bills/meter/${view.bill.contractId}'),
                      child: const Text('录读数 / 补录重算'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => _showAdjustSheet(context, view),
                      child: const Text('手动调整金额'),
                    ),
                  ] else ...[
                    _PaidInfoCard(view: view),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _showPaySheet(BuildContext context, BillView view) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PaySheet(billId: view.bill.id, total: view.bill.totalCents),
    ).then((_) => setState(() {}));
  }

  void _showAdjustSheet(BuildContext context, BillView view) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AdjustSheet(billId: view.bill.id),
    ).then((_) => setState(() {}));
  }

  /// 分享月账单：先弹底部选择面板，再按选项生成文本/照片并唤起系统分享
  void _shareMonthly(BuildContext context, BillView view) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _ShareSheet(billId: view.bill.id),
    );
  }
}

/// 分享月账单底部弹窗（原型 sh-share）
class _ShareSheet extends ConsumerStatefulWidget {
  const _ShareSheet({required this.billId});

  final int billId;

  @override
  ConsumerState<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<_ShareSheet> {
  late final Future<String> _previewFuture;

  // ShareOptions 默认口径（API 契约 §5）
  bool _includeSplits = true;
  bool _includePhotos = false;
  bool _includeAdjustments = true;
  bool _roommateVersion = false;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _previewFuture =
        ref.read(exportServiceProvider).monthlyBillText(widget.billId);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.86,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '分享月账单',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: '关闭',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _buildPreviewCard(colorScheme),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _optionChip(
                      icon: Icons.people_outline,
                      label: '含分摊明细',
                      selected: _includeSplits,
                      onSelected: (v) => setState(() => _includeSplits = v),
                    ),
                    _optionChip(
                      icon: Icons.photo_outlined,
                      label: '含抄表照片',
                      selected: _includePhotos,
                      onSelected: (v) => setState(() => _includePhotos = v),
                    ),
                    _optionChip(
                      icon: Icons.tune,
                      label: '含调整记录',
                      selected: _includeAdjustments,
                      onSelected: (v) =>
                          setState(() => _includeAdjustments = v),
                    ),
                    _optionChip(
                      icon: Icons.visibility_off_outlined,
                      label: '室友分摊版（隐藏房东信息）',
                      selected: _roommateVersion,
                      onSelected: (v) => setState(() => _roommateVersion = v),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '💡 生成纯文本卡片 → 微信 / 邮件 / 复制；室友分摊版自动隐藏房东信息',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.ios_share, size: 18),
                    label: Text(_sharing ? '正在分享…' : '分享'),
                    onPressed: _sharing ? null : _share,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewCard(ColorScheme colorScheme) {
    return FutureBuilder<String>(
      future: _previewFuture,
      builder: (context, snap) {
        final previewText = switch (snap.connectionState) {
          ConnectionState.done when snap.hasData => snap.data!,
          ConnectionState.done => '预览生成失败：${snap.error}',
          _ => '正在生成账单预览…',
        };
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withOpacity(0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.outline.withOpacity(0.4)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 180),
            child: SingleChildScrollView(
              child: Text(
                previewText,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.7,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _optionChip({
    required IconData icon,
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilterChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          color: selected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
        ),
      ),
      selected: selected,
      onSelected: onSelected,
      selectedColor: colorScheme.primaryContainer,
      checkmarkColor: colorScheme.primary,
      backgroundColor: colorScheme.surfaceContainerHighest,
      side: BorderSide(
        color: selected ? colorScheme.primary : colorScheme.outline.withOpacity(0.5),
      ),
    );
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final export = ref.read(exportServiceProvider);
      final options = ShareOptions(
        includeSplits: _includeSplits,
        includePhotos: _includePhotos,
        includeAdjustments: _includeAdjustments,
        roommateVersion: _roommateVersion,
      );
      final text = await export.monthlyBillText(widget.billId, options: options);
      const subject = 'RentBook 月账单';
      if (_includePhotos) {
        final photoPaths = await export.monthlyBillPhotoPaths(widget.billId);
        final files = <XFile>[
          ...photoPaths.map(XFile.new),
          XFile.fromData(
            Uint8List.fromList(utf8.encode(text)),
            mimeType: 'text/plain',
            name: '月账单.txt',
          ),
        ];
        await SharePlus.instance.share(
          ShareParams(text: text, subject: subject, files: files),
        );
      } else {
        await SharePlus.instance.share(
          ShareParams(text: text, subject: subject),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('分享失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}

/// 顶部合计卡（原型 L228-232：白底居中 —— 账期/大金额/状态徽章）
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.view});

  final BillView view;

  @override
  Widget build(BuildContext context) {
    final status = view.displayStatus;
    final (label, bg, fg) = switch (status) {
      BillDbStatus.paid => ('已交', appPalette(context, PaletteSlot.badgeGreenBg), const Color(0xFF34C759)),
      BillDbStatus.pending => ('待交', appPalette(context, PaletteSlot.badgeOrangeBg), const Color(0xFFFF9500)),
      BillDbStatus.overdue => ('逾期', appPalette(context, PaletteSlot.badgeRedBg), const Color(0xFFFF3B30)),
      BillDbStatus.upcoming => ('未开始', appPalette(context, PaletteSlot.badgeGreyBg), appPalette(context, PaletteSlot.textSecondary)),
    };
    // 已交徽章带支付方式（原型「已交 · 11-14 微信支付」）
    final badgeText = status == BillDbStatus.paid && view.bill.payMethod != null
        ? '$label · ${view.bill.payMethod}'
        : label;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.card),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appPalette(context, PaletteSlot.border)),
      ),
      child: Column(
        children: [
          Text(
            '${view.periodStart.month}月账期 · ${view.periodStart.month}/${view.periodStart.day} ~ ${view.periodEnd.month}/${view.periodEnd.day}',
            style: TextStyle(
              fontSize: 13,
              color: appPalette(context, PaletteSlot.textSecondary),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            formatCents(view.bill.totalCents),
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: appPalette(context, PaletteSlot.textPrimary),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
            child: Text(badgeText, style: TextStyle(fontSize: 12, color: fg)),
          ),
          // F-15 非整月徽章
          if (view.isPartial) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: appPalette(context, PaletteSlot.badgeGreyBg),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('非整月 · 房租按天折算',
                  style: TextStyle(
                      fontSize: 12,
                      color: appPalette(context, PaletteSlot.textSecondary))),
            ),
          ],
        ],
      ),
    );
  }
}

/// 费用明细卡（原型 L233-243：图标行 + 用量×单价标注 + 固定项 + 小计/调整/应付）
class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.view, required this.repo, this.meters = const []});

  final BillView view;
  final BillingRepository repo;
  final List<MeterEvent> meters;

  @override
  Widget build(BuildContext context) {
    final b = view.bill;
    final water = _meterOf(MeterKind.water);
    final elec = _meterOf(MeterKind.electricity);
    return _SectionCard(
      title: '费用明细',
      children: [
        _kv(context, '🏠 基本房租', formatCents(b.rentCents)),
        // 水电行带「用量 × 单价」标注（原型「10.8 m³ × ¥5.5」）
        if (b.waterCents > 0)
          _kv(context,
              '💧 水费${_usageNote(water, 'm³', repo.currentUnitPrice(view.bill.contractId, MeterKind.water))}',
              formatCents(b.waterCents)),
        if (b.elecCents > 0)
          _kv(context,
              '⚡ 电费${_usageNote(elec, 'kWh', repo.currentUnitPrice(view.bill.contractId, MeterKind.electricity))}',
              formatCents(b.elecCents)),
        if (b.fixedCents > 0) _kv(context, '🧹 固定费用（合同项）', formatCents(b.fixedCents)),
        if (b.adjustCents != 0)
          _kv(
            context,
            '手动调整',
            formatCents(b.adjustCents),
            valueColor: b.adjustCents < 0
                ? const Color(0xFF34C759)
                : const Color(0xFFFF9500),
          ),
        const Divider(height: 18),
        // 小计（不含调整）→ 应付（原型 L240/242）
        _kv(context, '小计', formatCents(view.subtotalCents),
            bold: true,
            valueColor: RentBookColors.primary),
        _kv(context, '应付', formatCents(b.totalCents), bold: true),
      ],
    );
  }

  /// 本账单对应账期的抄表行（水/电各一条，取 reading 最大那条——修正替换后同表型可有多行）
  MeterEvent? _meterOf(MeterKind kind) {
    MeterEvent? best;
    for (final m in meters) {
      if (m.kind != kind) continue;
      if (best == null || m.reading > best.reading) best = m;
    }
    return best;
  }

  /// 「（10.8 m³ × ¥5.5）」标注：抄表缺失时退化为空
  /// F39：读数回退时用 billableUsage 从 0 起算（28→8 记 8 m³）
  String _usageNote(MeterEvent? m, String unit, double unitPrice) {
    if (m == null) return '';
    final usage = billableUsage(m.reading, m.newMeterBase ?? m.previousReading);
    if (usage <= 0) return '';
    final p = unitPrice == unitPrice.roundToDouble()
        ? unitPrice.round().toString()
        : unitPrice.toString();
    return '（${_fmt(usage)} $unit × ¥$p）';
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  Widget _kv(BuildContext context, String k, String v,
          {bool bold = false, Color? valueColor}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(k,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: appPalette(context, PaletteSlot.chipText),
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  )),
            ),
            const SizedBox(width: 8),
            Text(
              v,
              style: TextStyle(
                fontSize: bold ? 16 : 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: valueColor ?? appPalette(context, PaletteSlot.textPrimary),
              ),
            ),
          ],
        ),
      );
}

/// 支付凭证卡（原型 L244-254：凭证缩略图 + 补传/更换 + 隐私说明）
///
/// proofPath 存在 → 缩略图（点击全屏）；不存在 → 「补传/更换」入口。
/// 已交账单才显示凭证区；未交账单提示在标记已交时附加。
class _ProofCard extends ConsumerStatefulWidget {
  const _ProofCard({required this.view});

  final BillView view;

  @override
  ConsumerState<_ProofCard> createState() => _ProofCardState();
}

class _ProofCardState extends ConsumerState<_ProofCard> {
  final _picker = ImagePicker();
  bool _uploading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final paid = widget.view.bill.status == BillDbStatus.paid;
    final proof = widget.view.bill.proofPath;
    return _SectionCard(
      title: '支付凭证',
      children: [
        if (!paid)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '标记已交时可附加转账/打款截图（可选）',
              style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
            ),
          )
        else ...[
          if (proof != null)
            GestureDetector(
              onTap: () => _showPhoto(context, proof),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 132,
                  height: 132,
                  child: Image.file(
                    File(proof),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: appPalette(context, PaletteSlot.chipBg),
                      alignment: Alignment.center,
                      child: const Text('🧾',
                          style: TextStyle(fontSize: 32)),
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                border: Border.all(
                    color: appPalette(context, PaletteSlot.border),
                    style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Text('🧾', style: TextStyle(fontSize: 32)),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: _uploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child:
                        CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.photo_camera_outlined, size: 18),
            label: Text(proof == null ? '补传凭证' : '更换凭证'),
            onPressed: _uploading ? null : _pickProof,
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFFFF3B30))),
        ],
        const SizedBox(height: 6),
        Text(
          '💡 仅本机存档备查，随 iCloud 备份',
          style: TextStyle(
              fontSize: 12,
              color: appPalette(context, PaletteSlot.textSecondary)),
        ),
      ],
    );
  }

  /// 相册选图 → 拷入 Documents/photos/ → 回写 bills.proof_path
  Future<void> _pickProof() async {
    setState(() {
      _error = null;
      _uploading = true;
    });
    try {
      final x = await _picker.pickImage(
          source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
      if (x == null) return;
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/photos');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file =
          File('${dir.path}/proof_${widget.view.bill.id}_$stamp.jpg');
      await file.writeAsBytes(await x.readAsBytes());
      await ref
          .read(billingRepositoryProvider)
          .updateProofPath(widget.view.bill.id, file.path);
      setState(() {});
    } catch (e) {
      setState(() => _error = '凭证保存失败：$e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showPhoto(BuildContext context, String path) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('支付凭证')),
        body: Center(
          child: InteractiveViewer(
            maxScale: 4,
            child: Image.file(File(path),
                errorBuilder: (_, __, ___) => const Text('照片已移动或删除')),
          ),
        ),
      ),
    ));
  }
}

/// 分摊卡（原型 L272-281：有室友 → 分摊明细；无室友 → 空态 + 去添加链接）
class _SplitCard extends ConsumerWidget {
  const _SplitCard({required this.view});

  final BillView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(billingRepositoryProvider);
    return FutureBuilder<List<SplitLineView>>(
      future: repo.billSplitLines(view.bill.id),
      builder: (context, snap) {
        final splits = snap.data ?? const <SplitLineView>[];
        final hasData = splits.isNotEmpty;
        return _SectionCard(
          title: '合租分摊',
          subtitle: hasData ? '${splits.length} 条分摊' : '添加室友后启用',
          children: [
            if (!hasData)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '未添加室友 · 无分摊，账单全额计入个人支出',
                    style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: appPalette(
                            context, PaletteSlot.textSecondary)),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    // 室友管理在合同详情页的「👥 室友」卡内（＋添加弹窗）；
                    // 此前跳 /contracts/:id/roommates 未有路由，真机点开报 Page Not Found。
                    onTap: () =>
                        context.push('/contracts/${view.bill.contractId}'),
                    child: const Text(
                      '去添加室友 ›',
                      style: TextStyle(
                          fontSize: 13,
                          color: RentBookColors.primary,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              )
            else
              for (final s in splits)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${s.roommateName} · ${s.split.kind == SplitKind.water ? '水' : '电'}',
                          style: TextStyle(
                              fontSize: 14,
                              color: appPalette(
                                  context, PaletteSlot.textPrimary)),
                        ),
                      ),
                      Text(
                        formatCents(s.split.amountCents),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: RentBookColors.primary),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 6),
            Text(
              '💡 房租与固定项默认不分摊；分摊明细随月账单一并分享',
              style: TextStyle(
                  fontSize: 12,
                  color: appPalette(context, PaletteSlot.textSecondary)),
            ),
          ],
        );
      },
    );
  }
}


/// 抄表记录卡（原型 L255-271：读数行 + 照片缩略图 + 补拍入口 + 隐私说明）
class _MeterCard extends StatelessWidget {
  const _MeterCard({required this.meters});

  final List<MeterEvent> meters;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '抄表记录',
      children: [
        if (meters.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '本期未抄表（水电费按 0 计，可在录读数页补录后重算）',
              style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
            ),
          )
        else ...[
          // 读数行（原型「1075.6 → 1086.4」）
          for (final m in meters)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Text(
                    m.kind == MeterKind.water ? '💧 水表' : '⚡ 电表',
                    style: TextStyle(
                        fontSize: 14,
                        color: appPalette(context, PaletteSlot.chipText)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_fmtReading(m.previousReading)} → ${_fmtReading(m.reading)}',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color:
                              appPalette(context, PaletteSlot.textPrimary)),
                    ),
                  ),
                  Text(
                    '${_fmtReading(billableUsage(m.reading, m.newMeterBase ?? m.previousReading))} ${m.kind == MeterKind.water ? 'm³' : 'kWh'}',
                    style: TextStyle(
                        fontSize: 13,
                        color: appPalette(
                            context, PaletteSlot.textSecondary)),
                  ),
                ],
              ),
            ),
          // 照片缩略图行（原型双列缩略图 + 补拍入口）
          if (meters.any((m) => m.photoPath != null)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                for (final m in meters.where((m) => m.photoPath != null))
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => _showPhoto(context, m.photoPath!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 96,
                          height: 96,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(
                                File(m.photoPath!),
                                // F43：cover 会裁掉底部烘焙水印条，改 contain 完整显示
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Container(
                                  color: appPalette(
                                      context, PaletteSlot.chipBg),
                                  alignment: Alignment.center,
                                  child: Text(
                                      m.kind == MeterKind.water
                                          ? '🚰'
                                          : '⚡',
                                      style: const TextStyle(
                                          fontSize: 26)),
                                ),
                              ),
                              // 底部水印信息条（原型 .wm：时间 + 读数值）
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  color: Colors.black54,
                                  padding: const EdgeInsets.fromLTRB(
                                      6, 3, 6, 3),
                                  child: Text(
                                    '📷 ${_fmtReading(m.reading)} ${m.kind == MeterKind.water ? 'm³' : 'kWh'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '💡 照片自动叠加时间水印与读数值；定位默认关闭（隐私）',
            style: TextStyle(
                fontSize: 12,
                color: appPalette(context, PaletteSlot.textSecondary)),
          ),
        ],
      ],
    );
  }

  String _fmtReading(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  /// 全屏查看水印照片
  void _showPhoto(BuildContext context, String path) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('抄表照片')),
        body: Center(
          child: InteractiveViewer(
            maxScale: 4,
            child: Image.file(File(path), errorBuilder: (_, __, ___) =>
                const Text('照片已移动或删除')),
          ),
        ),
      ),
    ));
  }
}

/// 已交信息卡
class _PaidInfoCard extends StatelessWidget {
  const _PaidInfoCard({required this.view});

  final BillView view;

  @override
  Widget build(BuildContext context) {
    final paid = view.bill;
    return _SectionCard(
      title: '支付信息',
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              const Expanded(child: Text('支付方式', style: TextStyle(fontSize: 14))),
              Text(
                paid.payMethod ?? '未记录',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        if (paid.paidAmountCents != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                const Expanded(child: Text('实付金额', style: TextStyle(fontSize: 14))),
                Text(
                  formatCents(paid.paidAmountCents!),
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF34C759)),
                ),
              ],
            ),
          ),
        if (paid.paidAt != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                const Expanded(child: Text('支付时间', style: TextStyle(fontSize: 14))),
                Text(
                  '${paid.paidAt!.year}-${paid.paidAt!.month}-${paid.paidAt!.day}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 通用分组卡
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
    this.subtitle,
  });

  final String title;

  /// 标题右侧的灰色小字（原型 h3 里的 span.sub，如「添加室友后启用」）
  final String? subtitle;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.card),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: appPalette(context, PaletteSlot.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(title,
                  style:
                      const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Text(subtitle!,
                    style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.textSecondary))),
              ],
            ],
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

/// 标记已交弹窗（支付方式选择 + 实付金额 F-16 + 可选截图 F-17 + 备注）
class _PaySheet extends ConsumerStatefulWidget {
  const _PaySheet({required this.billId, required this.total});

  final int billId;
  final int total;

  @override
  ConsumerState<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<_PaySheet> {
  String? _method;
  final _amountCtrl = TextEditingController();
  final _picker = ImagePicker();
  XFile? _proof;
  bool _picking = false;

  static const _methods = ['微信支付', '支付宝', '银行转账', '现金', '其他'];

  @override
  void initState() {
    super.initState();
    // F-16：预填应付金额，用户可改成实际支付额（如抹零、减免后实付）
    _amountCtrl.text = (widget.total / 100).toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickProof() async {
    setState(() => _picking = true);
    try {
      final x = await _picker.pickImage(
          source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
      if (x != null) setState(() => _proof = x);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('选图失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = double.tryParse(_amountCtrl.text.trim());
    final paidCents = parsed == null ? null : (parsed * 100).round();
    final diff = paidCents == null ? null : paidCents - widget.total;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('标记已交',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('应付 ${formatCents(widget.total)}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
          const SizedBox(height: 14),
          // F-16 实付金额
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '实付金额（元）',
              prefixText: '¥',
              helperText: diff == null
                  ? '请输入数字'
                  : diff == 0
                      ? '与应付一致'
                      : diff > 0
                          ? '多付 ${formatCents(diff)}'
                          : '少付 ${formatCents(-diff)}',
              helperStyle: TextStyle(
                  color: diff != null && diff != 0
                      ? const Color(0xFFFF9500)
                      : appPalette(context, PaletteSlot.textSecondary)),
            ),
          ),
          const SizedBox(height: 14),
          const Text('支付方式',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in _methods)
                GestureDetector(
                  onTap: () => setState(() => _method = m),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _method == m
                          ? RentBookColors.primary.withOpacity(0.12)
                          : appPalette(context, PaletteSlot.chipBg),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _method == m
                            ? RentBookColors.primary
                            : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      m,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            _method == m ? FontWeight.w600 : FontWeight.w400,
                        color: _method == m
                            ? RentBookColors.primary
                            : appPalette(context, PaletteSlot.chipText),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // F-17 可选截图
          OutlinedButton.icon(
            icon: _picking
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.photo_camera_outlined, size: 18),
            label: Text(_proof == null ? '附加支付截图（可选）' : '已选截图 · 点击更换'),
            onPressed: _picking ? null : _pickProof,
          ),
          if (_proof != null) ...[
            const SizedBox(height: 6),
            Text('📎 ${_proof!.name} · 仅本机存档，随 iCloud 备份',
                style: TextStyle(
                    fontSize: 12,
                    color: appPalette(context, PaletteSlot.textSecondary))),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _method == null || paidCents == null || paidCents <= 0
                  ? null
                  : () async {
                      final repo = ref.read(billingRepositoryProvider);
                      await repo.markPaid(widget.billId,
                          payMethod: _method, paidAmountCents: paidCents);
                      // 标记已交后立即取消本账单所有 pending 通知，
                      // 阻止已排的提前/逾期提醒在已交后继续送达。
                      await NotificationService.instance
                          .cancelForBill(widget.billId);
                      // F-17：截图拷入 Documents/photos/ 并回写凭证路径
                      if (_proof != null) {
                        final docs = await getApplicationDocumentsDirectory();
                        final dir = Directory('${docs.path}/photos');
                        if (!dir.existsSync()) dir.createSync(recursive: true);
                        final stamp = DateTime.now().millisecondsSinceEpoch;
                        final file = File(
                            '${dir.path}/proof_${widget.billId}_$stamp.jpg');
                        await file.writeAsBytes(await _proof!.readAsBytes());
                        await repo.updateProofPath(widget.billId, file.path);
                      }
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        context.go('/bills');
                      }
                    },
              child: const Text('确认已交'),
            ),
          ),
        ],
      ),
    );
  }
}

/// 手动调整弹窗（减免/补收 + 金额 + 备注）
class _AdjustSheet extends ConsumerStatefulWidget {
  const _AdjustSheet({required this.billId});

  final int billId;

  @override
  ConsumerState<_AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends ConsumerState<_AdjustSheet> {
  bool _deduct = true; // true=减免 false=补收
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('手动调整',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _deduct = true),
                  child: _modeChip('减免（-）', _deduct),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _deduct = false),
                  child: _modeChip('补收（+）', !_deduct),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '金额（元）',
              hintText: '如 123.5',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              hintText: '如：漏损协商减免',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                final cents = yuanToCents(_amountCtrl.text);
                if (cents == null || cents == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入有效金额')),
                  );
                  return;
                }
                await ref
                    .read(billingRepositoryProvider)
                    .adjustBill(widget.billId, _deduct ? -cents : cents,
                        note: _noteCtrl.text.trim().isEmpty
                            ? null
                            : _noteCtrl.text.trim());
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('保存调整'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeChip(String label, bool on) => Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on
              ? RentBookColors.primary.withOpacity(0.12)
              : appPalette(context, PaletteSlot.chipBg),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: on ? RentBookColors.primary : Colors.transparent),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            color: on ? RentBookColors.primary : appPalette(context, PaletteSlot.chipText),
          ),
        ),
      );
}
