/// 账单列表 Tab —— 状态筛选 + 卡片列表（原型 s-bills L209-222 还原）
///
/// 原型结构：nav 右上「筛选」action（原型为弹窗；本页已用四段 seg 内联筛选，
/// action 改为打开同一组筛选的弹窗简化版）+ 卡片列表 + 归档小字。
/// M2：全部/待交/已交/逾期 四段筛选（overdue 为展示态：pending+过期）。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/billing_repository.dart';
import '../../providers/providers.dart';

/// 筛选段
enum _Filter { all, pending, paid, overdue }

extension on _Filter {
  String get label => switch (this) {
        _Filter.all => '全部',
        _Filter.pending => '待交',
        _Filter.paid => '已交',
        _Filter.overdue => '逾期',
      };

  List<BillDbStatus>? get statuses => switch (this) {
        _Filter.all => null,
        _Filter.pending => [BillDbStatus.pending, BillDbStatus.upcoming],
        _Filter.paid => [BillDbStatus.paid],
        _Filter.overdue => [BillDbStatus.overdue],
      };
}

/// 账单 Tab
class BillsPage extends ConsumerStatefulWidget {
  const BillsPage({super.key});

  @override
  ConsumerState<BillsPage> createState() => _BillsPageState();
}

class _BillsPageState extends ConsumerState<BillsPage> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final bills = ref.watch(billsProvider(_filter.statuses));
    return Scaffold(
      backgroundColor: appPalette(context, PaletteSlot.scaffold),
      appBar: AppBar(
        title: const Text('账单'),
        actions: [
          // 原型 nav 右上「筛选」action：打开筛选弹窗（与 seg 同一状态源）
          TextButton(
            onPressed: () => _showFilterSheet(),
            child: const Text(
              '筛选',
              style: TextStyle(
                fontSize: 14,
                color: RentBookColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // seg 四段筛选（原型 bill-filter）
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                for (final f in _Filter.values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: f == _Filter.overdue ? 0 : 8),
                      child: _FilterChip(
                        label: f.label,
                        selected: _filter == f,
                        onTap: () => setState(() => _filter = f),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: bills.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('加载失败：$e')),
              data: (list) => list.isEmpty
                  ? const _EmptyBills()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _BillCard(view: list[i]),
                    ),
            ),
          ),
          // 归档小字（原型 L220）
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 2),
            child: Text(
              '— 更早的账单属于上一份合同（已归档）—',
              style: TextStyle(
                fontSize: 12,
                color: appPalette(context, PaletteSlot.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 筛选弹窗（原型 sh-filter 的简化版：同一份 chips，选中即关闭）
  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: appPalette(ctx, PaletteSlot.card),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('筛选账单',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: appPalette(ctx, PaletteSlot.textPrimary))),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in _Filter.values)
                  _FilterChip(
                    label: f.label,
                    selected: _filter == f,
                    onTap: () {
                      setState(() => _filter = f);
                      Navigator.of(ctx).pop();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 筛选 chip（原型 seg 按钮：选中实心主色，未选浅底）
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? RentBookColors.primary
              : appPalette(context, PaletteSlot.chipBg),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? Colors.white
                : appPalette(context, PaletteSlot.chipText),
          ),
        ),
      ),
    );
  }
}

/// 空态
class _EmptyBills extends StatelessWidget {
  const _EmptyBills();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🧾', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 12),
            Text('暂无账单',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: appPalette(context, PaletteSlot.textPrimary))),
            const SizedBox(height: 6),
            Text('在合同里生成账单后，这里会按月列出',
                style: TextStyle(
                    fontSize: 13,
                    color: appPalette(context, PaletteSlot.textSecondary))),
          ],
        ),
      );
}

/// 账单卡片（原型 bill-list 行卡：月份徽标 + 账期 + 合同名 + 金额 + 状态徽章）
class _BillCard extends StatelessWidget {
  const _BillCard({required this.view});

  final BillView view;

  @override
  Widget build(BuildContext context) {
    final status = view.displayStatus;
    final meta = _statusMeta(context, status);
    return GestureDetector(
      onTap: () => context.push('/bills/${view.bill.id}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: appPalette(context, PaletteSlot.card),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: appPalette(context, PaletteSlot.border)),
        ),
        child: Row(
          children: [
            // 左：月份徽标
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: RentBookColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                '${view.dueDate.month}月',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: RentBookColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${view.periodStart.month}/${view.periodStart.day} - ${view.periodEnd.month}/${view.periodEnd.day}',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: appPalette(context, PaletteSlot.textPrimary)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    view.contractTitle,
                    style: TextStyle(
                        fontSize: 12,
                        color:
                            appPalette(context, PaletteSlot.textSecondary)),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatCents(view.bill.totalCents),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: appPalette(context, PaletteSlot.textPrimary),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: meta.$2,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    meta.$1,
                    style: TextStyle(fontSize: 11, color: meta.$3),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 状态徽章（文案 / 底色 / 字色）
  (String, Color, Color) _statusMeta(
          BuildContext context, BillDbStatus status) =>
      switch (status) {
        BillDbStatus.paid => (
          '已交',
          appPalette(context, PaletteSlot.badgeGreenBg),
          const Color(0xFF34C759),
        ),
        BillDbStatus.pending => (
          '待交',
          appPalette(context, PaletteSlot.badgeOrangeBg),
          const Color(0xFFFF9500),
        ),
        BillDbStatus.overdue => (
          '逾期',
          appPalette(context, PaletteSlot.badgeRedBg),
          const Color(0xFFE05252),
        ),
        BillDbStatus.upcoming => (
          '未计费',
          appPalette(context, PaletteSlot.chipBg),
          appPalette(context, PaletteSlot.textSecondary),
        ),
      };
}