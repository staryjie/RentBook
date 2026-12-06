/// 账单详情页 —— 明细卡 + 抄表记录 + 操作（原型 s-bill 还原）
///
/// M2：明细四行（房租/水费/电费/固定项）+ 调整行；操作=标记已交（弹窗）、
/// 手动调整（弹窗）。状态徽章与列表同源。
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/billing_repository.dart';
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
                  _DetailCard(view: view),
                  const SizedBox(height: 12),
                  _MeterCard(meters: meters),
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
                      child: const Text('标记已交'),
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
                      child: const Text('手动调整'),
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

  /// 分享月账单文本（M6：ExportService 生成纯文本 → 系统分享面板）
  Future<void> _shareMonthly(BuildContext context, BillView view) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final text = await ref
          .read(exportServiceProvider)
          .monthlyBillText(view, splits: const []);
      await ref.read(exportServiceProvider).shareText(text);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('分享失败：$e')));
    }
  }
}

/// 顶部合计卡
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
      BillDbStatus.upcoming => ('未开始', appPalette(context, PaletteSlot.chipBg), appPalette(context, PaletteSlot.textSecondary)),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [RentBookColors.primaryLight, RentBookColors.primary],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${view.periodStart.month}/${view.periodStart.day} - ${view.periodEnd.month}/${view.periodEnd.day}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration:
                    BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
                child: Text(label, style: TextStyle(fontSize: 12, color: fg)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '本期应付',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            formatCents(view.bill.totalCents),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${view.contractTitle} · 交租日 ${view.dueDate.month}/${view.dueDate.day}',
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.85)),
          ),
        ],
      ),
    );
  }
}

/// 费用明细卡
class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.view});

  final BillView view;

  @override
  Widget build(BuildContext context) {
    final b = view.bill;
    return _SectionCard(
      title: '费用明细',
      children: [
        _kv(context, '基本房租', formatCents(b.rentCents)),
        if (b.waterCents > 0) _kv(context, '水费', formatCents(b.waterCents)),
        if (b.elecCents > 0) _kv(context, '电费', formatCents(b.elecCents)),
        if (b.fixedCents > 0) _kv(context, '固定费用', formatCents(b.fixedCents)),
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
        _kv(context, '合计', formatCents(b.totalCents), bold: true),
      ],
    );
  }

  Widget _kv(BuildContext context, String k, String v, {bool bold = false, Color? valueColor}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
              child: Text(k,
                  style: TextStyle(
                    fontSize: 14,
                    color: appPalette(context, PaletteSlot.chipText),
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  )),
            ),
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

/// 抄表记录卡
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
        else
          for (final m in meters)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        m.kind == MeterKind.water ? '💧 水表' : '⚡ 电表',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${_fmtReading(m.previousReading)} → ${_fmtReading(m.reading)}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        '${_fmtReading(m.reading - m.previousReading)} ${m.kind == MeterKind.water ? 'm³' : 'kWh'}',
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xFF8E8E93)),
                      ),
                    ],
                  ),
                  if (m.photoPath != null) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _showPhoto(context, m.photoPath!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(m.photoPath!),
                          height: 132,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 44,
                            alignment: Alignment.center,
                            color: appPalette(context, PaletteSlot.chipBg),
                            child: const Text('照片已移动或删除',
                                style: TextStyle(
                                    fontSize: 12, color: Color(0xFF8E8E93))),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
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
  const _SectionCard({required this.title, required this.children});

  final String title;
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
          Text(title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

/// 标记已交弹窗（支付方式选择 + 备注）
class _PaySheet extends ConsumerStatefulWidget {
  const _PaySheet({required this.billId, required this.total});

  final int billId;
  final int total;

  @override
  ConsumerState<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<_PaySheet> {
  String? _method;

  static const _methods = ['微信支付', '支付宝', '银行转账', '现金', '其他'];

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
          const Text('标记已交',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('合计 ${formatCents(widget.total)}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
          const SizedBox(height: 14),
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
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _method == null
                  ? null
                  : () async {
                      await ref
                          .read(billingRepositoryProvider)
                          .markPaid(widget.billId, payMethod: _method);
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
