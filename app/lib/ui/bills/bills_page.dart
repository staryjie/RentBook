/// 账单列表 Tab —— 多维筛选（状态多选 / 年份 / 合同）+ 卡片列表（原型 s-bills 还原）
///
/// 原型结构：nav 右上「筛选」action 打开筛选弹窗（原型 sh-filter：
/// 状态多选 + 年份单选 + 合同单选 + 应用/重置）+ 四段 seg 快捷筛选 + 卡片列表 + 归档小字。
/// 状态支持多选（all 与其他互斥）；年份/合同过滤因 provider 不支持，在 UI 层完成。
/// overdue 为展示态（pending+过期），由 repository 按交租日解析。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/billing_repository.dart';
import '../../domain/contract.dart';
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
  /// 状态多选集合：默认「全部」语义；all 与其他项互斥
  Set<_Filter> _selected = {_Filter.all};

  /// 传给 billsProvider 的状态参数（缓存实例，避免每次 build 生成新 List 导致 provider 反复重建）
  List<BillDbStatus>? _statuses;

  /// 年份筛选：null 表示全部
  int? _year;

  /// 合同筛选：null 表示全部
  int? _contractId;

  @override
  void initState() {
    super.initState();
    _statuses = _computeStatuses(_selected);
  }

  /// 把多选状态集合合并成 provider 需要的数据库状态列表
  /// （含 all 或空集 → null 表示不过滤；overdue 交给 repository 按展示态解析）
  List<BillDbStatus>? _computeStatuses(Set<_Filter> selected) {
    if (selected.isEmpty || selected.contains(_Filter.all)) return null;
    final merged = <BillDbStatus>{};
    for (final f in selected) {
      merged.addAll(f.statuses ?? const <BillDbStatus>[]);
    }
    return merged.toList();
  }

  /// 统一更新状态选择（同步刷新缓存的 provider 参数）
  void _setSelected(Set<_Filter> next) {
    setState(() {
      _selected = next;
      _statuses = _computeStatuses(next);
    });
  }

  /// 状态切换：all 与其他互斥，选中即刷新（由调用方决定是否关弹窗）
  void _toggleStatus(_Filter f) {
    final next = Set<_Filter>.from(_selected);
    if (f == _Filter.all) {
      // 点「全部」直接回到单选全部
      next
        ..clear()
        ..add(_Filter.all);
    } else {
      // 点具体状态：先移除 all，再按需增删；全清则回退到全部
      next.remove(_Filter.all);
      if (next.contains(f)) {
        next.remove(f);
      } else {
        next.add(f);
      }
      if (next.isEmpty) next.add(_Filter.all);
    }
    _setSelected(next);
  }

  @override
  Widget build(BuildContext context) {
    final bills = ref.watch(billsProvider(_statuses));
    final contracts = ref.watch(contractsProvider);
    return Scaffold(
      backgroundColor: appPalette(context, PaletteSlot.scaffold),
      appBar: AppBar(
        title: const Text('账单'),
        actions: [
          // 原型 nav 右上「筛选」action：打开筛选弹窗（与 seg 同一状态源）
          TextButton(
            onPressed: () => _showFilterSheet(
                  bills.value ?? const <BillView>[],
                  contracts.value ?? const <Contract>[],
                ),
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
                        selected: _selected.length == 1 && _selected.contains(f),
                        onTap: () => _setSelected({f}),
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
              data: (list) {
                // provider 不支持年份/合同维度，在 UI 层按当前选择过滤
                var visible = list;
                if (_year != null) {
                  visible =
                      visible.where((v) => v.periodStart.year == _year).toList();
                }
                if (_contractId != null) {
                  visible = visible
                      .where((v) => v.bill.contractId == _contractId)
                      .toList();
                }
                return visible.isEmpty
                    ? const _EmptyBills()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        itemCount: visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _BillCard(view: visible[i]),
                      );
              },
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

  /// 筛选弹窗（原型 sh-filter：状态多选 + 年份单选 + 合同单选 + 应用/重置）
  ///
  /// [allBills] / [allContracts] 由 build 传入，用于生成年份与合同选项；
  /// 年份从当前（状态过滤后的）账单列表动态提取，倒序排列。
  void _showFilterSheet(
    List<BillView> allBills,
    List<Contract> allContracts,
  ) {
    final yearSet = <int>{};
    for (final v in allBills) {
      yearSet.add(v.periodStart.year);
    }
    final years = yearSet.toList()..sort((a, b) => b.compareTo(a)); // 年份倒序

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          // 分组小标题
          Widget sectionLabel(String text) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    color: appPalette(ctx, PaletteSlot.textSecondary),
                  ),
                ),
              );

          return Container(
            decoration: BoxDecoration(
              color: appPalette(ctx, PaletteSlot.card),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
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
                const SizedBox(height: 16),
                // ① 状态（可多选）：选中即刷新列表与 seg，但弹窗保持打开
                sectionLabel('状态（可多选）'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _Filter.values)
                      _FilterChip(
                        label: f.label,
                        selected: _selected.contains(f),
                        onTap: () {
                          _toggleStatus(f); // 内部已触发父 setState
                          setSheetState(() {}); // 刷新弹窗内 chip 高亮
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                // ② 年份（单选）：null 表示全部
                sectionLabel('年份'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: '全部',
                      selected: _year == null,
                      onTap: () {
                        setState(() => _year = null);
                        setSheetState(() {});
                      },
                    ),
                    for (final y in years)
                      _FilterChip(
                        label: '$y',
                        selected: _year == y,
                        onTap: () {
                          setState(() => _year = y);
                          setSheetState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                // ③ 合同（单选）：null 表示全部
                sectionLabel('合同'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: '全部',
                      selected: _contractId == null,
                      onTap: () {
                        setState(() => _contractId = null);
                        setSheetState(() {});
                      },
                    ),
                    for (final c in allContracts)
                      _FilterChip(
                        label: c.title,
                        selected: _contractId == c.id,
                        onTap: () {
                          setState(() => _contractId = c.id);
                          setSheetState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                // 应用（关闭并保持当前选择）/ 重置（清空并关闭）
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        label: '应用',
                        primary: true,
                        onTap: () => Navigator.of(ctx).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionButton(
                        label: '重置',
                        primary: false,
                        onTap: () {
                          setState(() {
                            _selected = {_Filter.all};
                            _statuses = _computeStatuses(_selected);
                            _year = null;
                            _contractId = null;
                          });
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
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

/// 弹窗操作按钮（应用=实心主色，重置=浅底描边）
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary
              ? RentBookColors.primary
              : appPalette(context, PaletteSlot.chipBg),
          borderRadius: BorderRadius.circular(10),
          border: primary
              ? null
              : Border.all(color: appPalette(context, PaletteSlot.border)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: primary
                ? Colors.white
                : appPalette(context, PaletteSlot.textPrimary),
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
                // F-15 非整月徽章（首期/衔接期，房租按天折算）
                if (view.isPartial) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: appPalette(context, PaletteSlot.badgeGreyBg),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '非整月',
                      style: TextStyle(
                          fontSize: 11,
                          color: appPalette(context, PaletteSlot.textSecondary)),
                    ),
                  ),
                ],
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
