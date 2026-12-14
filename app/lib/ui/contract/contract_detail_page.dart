/// 合同详情 —— 概览 + 押金 + 固定项 + 室友 + 管理操作（M5，原型 s-contract 还原）
///
/// 结构：hero 概览卡（租金/租期/交租日/状态）、押金卡（状态徽章+退还进度+管理）、
/// 固定项卡（启用列表+停用入口）、室友卡（手动添加，整租空态）、调价卡（当前单价+调价）、
/// 危险区（结束合同 / 续租）。
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/money.dart';
import '../../core/notification_service.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/reminder_repository.dart';
import '../../domain/attachment.dart';
import '../../domain/contract.dart';
import '../../domain/payment_day.dart';
import '../../providers/providers.dart';
import 'payment_day_picker.dart';

/// 合同详情页（/contracts/:id）
class ContractDetailPage extends ConsumerStatefulWidget {
  const ContractDetailPage({required this.id, super.key});

  final int id;

  @override
  ConsumerState<ContractDetailPage> createState() => _ContractDetailPageState();
}

class _ContractDetailPageState extends ConsumerState<ContractDetailPage> {
  /// 编辑合同/调价返回后递增，驱动价格卡与概览卡重新读取（改价自下期生效，需立即展示新价）。
  int _priceRevision = 0;

  Future<void> _openEdit() async {
    await context.push('/contracts/${widget.id}/edit');
    if (mounted) setState(() => _priceRevision++);
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final roommates = ref.watch(contractRepositoryProvider).watchRoommates(widget.id);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: const Text('合同详情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: '编辑合同',
            onPressed: _openEdit,
          ),
        ],
      ),
      body: FutureBuilder(
        future: db.getContract(widget.id),
        builder: (context, snap) {
          final c = snap.data;
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (c == null) {
            return const Center(child: Text('合同不存在'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _OverviewCard(
                c: c,
                onPaydayTap: () => _showPaydaySheet(c),
              ),
              const SizedBox(height: 12),
              // 主操作：录读数计费（M6 冒烟补——此前详情页无入口直达 /bills/meter/:id）
              // push 而非 go：录读数是根级全屏路由，go 会替换整个壳导致返回丢栈
              FilledButton.icon(
                onPressed: () => context.push('/bills/meter/${c.id}'),
                icon: const Icon(Icons.speed, size: 20),
                label: const Text('录读数 · 生成本期账单'),
              ),
              const SizedBox(height: 12),
              // 换表登记（原型 s-replace）：登记旧表止数与新表底数，写入带
              // newMeterBase 的 meter_event，后续读数按新表底数计费。
              // 同录读数页用 push：根级全屏路由，go 会替换整个壳导致返回丢栈
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('/contracts/${widget.id}/meter-replace'),
                icon: const Icon(Icons.swap_horiz, size: 20),
                label: const Text('🔁 换表登记'),
              ),
              const SizedBox(height: 12),
              _DepositCard(c: c, onManage: () => _showDepositSheet(c)),
              const SizedBox(height: 12),
              _FeesCard(contractId: widget.id),
              const SizedBox(height: 12),
              _RoommatesCard(contractId: widget.id, stream: roommates),
              const SizedBox(height: 12),
              _PriceCard(
                contractId: widget.id,
                rentCents: c.monthlyRentCents,
                revision: _priceRevision,
              ),
              const SizedBox(height: 12),
              _AttachmentsCard(contractId: widget.id),
              const SizedBox(height: 12),
              if (c.status == ContractStatus.active) ...[
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRenewSheet(c),
                      icon: const Icon(Icons.event_repeat, size: 18),
                      label: const Text('续租'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFF3B30),
                      ),
                      onPressed: () => _showEndSheet(c),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('结束合同'),
                    ),
                  ),
                ]),
              ] else
                const _EndedBanner(),
            ],
          );
        },
      ),
    );
  }

  // ============ 弹窗（原型 sh-deposit / sh-price / sh-endcontract 还原） ============

  void _showDepositSheet(Contract c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DepositSheet(contract: c),
    );
  }

  void _showRenewSheet(Contract c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RenewSheet(contract: c),
    );
  }

  void _showPaydaySheet(Contract c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PaydaySheet(
        contractId: c.id!,
        paymentDay: c.paymentDay,
      ),
    );
  }

  void _showEndSheet(Contract c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EndSheet(contract: c),
    );
  }
}

// ============ 概览卡 ============

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.c, required this.onPaydayTap});

  final Contract c;
  final VoidCallback onPaydayTap;

  @override
  Widget build(BuildContext context) {
    final ended = c.status == ContractStatus.ended;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: ended
            ? const LinearGradient(colors: [Color(0xFF8E8E93), Color(0xFF6D6D72)])
            : const LinearGradient(
                colors: [RentBookColors.primaryLight, RentBookColors.primary]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🏠', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(c.title,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(c.status.label,
                    style: const TextStyle(fontSize: 12, color: Colors.white)),
              ),
            ],
          ),
          if (c.address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(c.address,
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
          const Divider(height: 24, color: Colors.white24),
          _kv('月租金', formatCents(c.monthlyRentCents)),
          _kv(
            '租期',
            '${c.startDate.year}-${_two(c.startDate.month)}-${_two(c.startDate.day)}'
            ' ~ ${c.endDate.year}-${_two(c.endDate.month)}-${_two(c.endDate.day)}',
          ),
          _kv(
            '交租日',
            c.paymentDay == 31 ? '每月月末 · 修改 ›' : '每月 ${c.paymentDay} 号 · 修改 ›',
            onTap: onPaydayTap,
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {VoidCallback? onTap}) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 13, color: Colors.white70)),
          Text(v,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(8), child: row);
  }

  String _two(int n) => n.toString().padLeft(2, '0');
}

// ============ 押金卡 ============

class _DepositCard extends StatelessWidget {
  const _DepositCard({required this.c, required this.onManage});

  final Contract c;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final returned = c.depositReturnedCents ?? 0;
    final progress =
        c.depositCents == 0 ? 0.0 : (returned / c.depositCents).clamp(0.0, 1.0);
    return _SectionCard(
      title: '💰 押金',
      trailing: TextButton(
        onPressed: onManage,
        child: const Text('管理'),
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatCents(c.depositCents),
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800)),
            _depositBadge(context, c.depositStatus),
          ],
        ),
        if (c.depositCents > 0) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: appPalette(context, PaletteSlot.border),
              valueColor: AlwaysStoppedAnimation(
                c.depositStatus == DepositStatus.disputed
                    ? const Color(0xFFFF3B30)
                    : RentBookColors.green,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            switch (c.depositStatus) {
              DepositStatus.none => '尚未收取押金',
              DepositStatus.held => '押金在管，退租时结算',
              DepositStatus.partial => '已退 ${formatCents(returned)}，剩 ${formatCents(c.depositCents - returned)}',
              DepositStatus.returned => '已全额退还 ${formatCents(returned)}',
              DepositStatus.disputed => '纠纷中，已退 ${formatCents(returned)}',
            },
            style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
        ],
        if (c.depositNote != null && c.depositNote!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('备注：${c.depositNote}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
        ],
      ],
    );
  }

  Widget _depositBadge(BuildContext context, DepositStatus s) {
    final (Color bg, Color fg) = switch (s) {
      DepositStatus.none => (appPalette(context, PaletteSlot.chipBg), appPalette(context, PaletteSlot.textSecondary)),
      DepositStatus.held => (const Color(0x1A34C759), const Color(0xFF34C759)),
      DepositStatus.partial => (const Color(0x1AFF9500), const Color(0xFFFF9500)),
      DepositStatus.returned => (const Color(0x1A34C759), const Color(0xFF34C759)),
      DepositStatus.disputed => (const Color(0x1AFF3B30), const Color(0xFFFF3B30)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(s.label, style: TextStyle(fontSize: 12, color: fg)),
    );
  }
}

// ============ 固定费用项卡 ============

class _FeesCard extends ConsumerStatefulWidget {
  const _FeesCard({required this.contractId});

  final int contractId;

  @override
  ConsumerState<_FeesCard> createState() => _FeesCardState();
}

class _FeesCardState extends ConsumerState<_FeesCard> {
  List<FixedFee>? _fees;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fees = await ref
        .read(contractRepositoryProvider)
        .activeFees(widget.contractId);
    if (mounted) setState(() => _fees = fees);
  }

  @override
  Widget build(BuildContext context) {
    final fees = _fees;
    return _SectionCard(
      title: '🧾 固定费用项',
      trailing: TextButton(
        onPressed: () => _showAddFeeSheet(),
        child: const Text('＋ 启用'),
      ),
      children: [
        if (fees == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (fees.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '未启用固定项（清洁费/物业费/网费等，跟合同走）',
              style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
            ),
          )
        else
          for (final f in fees)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(f.name,
                        style: const TextStyle(fontSize: 14)),
                  ),
                  Text('${formatCents(f.amountCents)}/月',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _deactivate(f),
                    child: const Text('停用',
                        style: TextStyle(
                            fontSize: 12, color: Color(0xFFFF3B30))),
                  ),
                ],
              ),
            ),
        const Text(
          '启用/停用自下一账期生效，历史账单不回溯',
          style: TextStyle(fontSize: 11, color: Color(0xFFAEAEB2)),
        ),
      ],
    );
  }

  Future<void> _deactivate(FixedFee f) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('停用固定项'),
        content: Text('「${f.name}」自下一账期起不再计费，历史账单保持不变。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('停用')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(contractRepositoryProvider).deactivateFee(f.id);
      await _load();
    }
  }

  void _showAddFeeSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddFeeSheet(contractId: widget.contractId),
    ).then((_) => _load());
  }
}

// ============ 室友卡 ============

class _RoommatesCard extends StatelessWidget {
  const _RoommatesCard({required this.contractId, required this.stream});

  final int contractId;
  final Stream<List<Roommate>> stream;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '👥 室友',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => _AddRoommateSheet(contractId: contractId),
            ),
            child: const Text('＋ 添加'),
          ),
          TextButton(
            onPressed: () =>
                context.push('/contracts/$contractId/roommates'),
            child: const Text('管理分摊规则 ›'),
          ),
        ],
      ),
      children: [
        StreamBuilder<List<Roommate>>(
          stream: stream,
          builder: (context, snap) {
            final list = snap.data ?? const <Roommate>[];
            if (list.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '暂无室友（整租无需添加；合租请手动添加，用于分摊）',
                  style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                ),
              );
            }
            return Column(
              children: [
                for (final r in list)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor:
                              const Color(0x1A2F6FE8),
                          child: Text(
                            r.name.characters.first.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 12,
                                color: RentBookColors.primary),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(r.name,
                              style: const TextStyle(fontSize: 14)),
                        ),
                        GestureDetector(
                          onTap: () => _remove(context, r),
                          child: const Text('移除',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFFF3B30))),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _remove(BuildContext context, Roommate r) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移除室友'),
        content: Text('移除「${r.name}」？其分摊规则将一并删除。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('移除')),
        ],
      ),
    );
    if (confirmed == true) {
      if (!context.mounted) return;
      final repo = ProviderScope.containerOf(context)
          .read(contractRepositoryProvider);
      await repo.removeRoommate(r.id);
    }
  }
}

// ============ 价格卡（当前单价 + 调价入口） ============

class _PriceCard extends ConsumerStatefulWidget {
  const _PriceCard({
    required this.contractId,
    required this.rentCents,
    this.revision = 0,
  });

  final int contractId;
  final int rentCents;
  final int revision;

  @override
  ConsumerState<_PriceCard> createState() => _PriceCardState();
}

class _PriceCardState extends ConsumerState<_PriceCard> {
  PriceHistoryData? _current;
  PriceHistoryData? _pending;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _PriceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision ||
        oldWidget.rentCents != widget.rentCents) {
      _load();
    }
  }

  Future<void> _load() async {
    final repo = ref.read(contractRepositoryProvider);
    final history = await repo.priceHistory(widget.contractId);
    final now = DateTime.now();
    // 价格史按 effectiveFrom 倒序：第一条即「最新一条」（改价后立即出现）。
    // 生效日 > 今天的是「下期待生效」，<= 今天的是「当前生效」。
    PriceHistoryData? current;
    PriceHistoryData? pending;
    for (final row in history) {
      if (row.effectiveFrom.isAfter(now)) {
        pending ??= row;
      } else {
        current ??= row;
        break;
      }
    }
    if (mounted) {
      setState(() {
        _current = current;
        _pending = pending;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 主显示优先展示「最新一条价格」（用户刚改的价，立即可见）；
    // 若该价生效日在未来，额外标注下期生效 + 本期仍按旧价。
    final latest = _pending ?? _current;
    final current = _current;
    return _SectionCard(
      title: '💵 当前价格',
      trailing: TextButton(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => _ChangePriceSheet(
            contractId: widget.contractId,
            rentCents: widget.rentCents,
            water: latest?.waterUnitPrice ?? 0,
            elec: latest?.elecUnitPrice ?? 0,
          ),
        ).then((_) => _load()),
        child: const Text('调价'),
      ),
      children: [
        Row(
          children: [
            Expanded(child: _priceCell('房租', formatCents(widget.rentCents))),
            Expanded(
                child: _priceCell(
                    '水', latest == null ? '—' : '¥${latest.waterUnitPrice}/m³')),
            Expanded(
                child: _priceCell(
                    '电', latest == null ? '—' : '¥${latest.elecUnitPrice}/kWh')),
          ],
        ),
        if (latest != null && _pending == null) ...[
          const SizedBox(height: 6),
          Text(
            '生效于 ${latest.effectiveFrom.year}-${_two(latest.effectiveFrom.month)}-${_two(latest.effectiveFrom.day)}（调价不回溯历史账单）',
            style: const TextStyle(fontSize: 11, color: Color(0xFFAEAEB2)),
          ),
        ],
        if (_pending != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3EC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '⏳ 新价自 ${_pending!.effectiveFrom.year}-${_two(_pending!.effectiveFrom.month)}-${_two(_pending!.effectiveFrom.day)}（下期账单）起生效',
                  style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF2B6A3A),
                      fontWeight: FontWeight.w600),
                ),
                if (current != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    '本期账单仍按：水 ¥${current.waterUnitPrice}/m³ · 电 ¥${current.elecUnitPrice}/kWh',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF4A7A55)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _priceCell(String k, String v) => Column(
        children: [
          Text(k, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
          const SizedBox(height: 2),
          Text(v,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      );

  String _two(int n) => n.toString().padLeft(2, '0');
}

// ============ 合同附件卡（原型 s-contract：附件列表/添加/删除） ============

class _AttachmentsCard extends ConsumerStatefulWidget {
  const _AttachmentsCard({required this.contractId});

  final int contractId;

  @override
  ConsumerState<_AttachmentsCard> createState() => _AttachmentsCardState();
}

class _AttachmentsCardState extends ConsumerState<_AttachmentsCard> {
  List<Attachment> _items = const <Attachment>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ref
          .read(contractRepositoryProvider)
          .attachments(widget.contractId);
      if (mounted) setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _items = const <Attachment>[]);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: '📎 合同附件',
      trailing: TextButton(
        onPressed: _add,
        child: const Text('＋ 添加附件'),
      ),
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('附件加载中…',
                style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
          )
        else if (_items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('暂无附件（合同扫描件/补充协议可添加）',
                style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
          )
        else
          Column(
            children: [
              for (final a in _items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.insert_drive_file_outlined,
                          size: 18, color: Color(0xFF8E8E93)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_fileName(a.filePath),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13)),
                            Text(a.mimeType,
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFFAEAEB2))),
                          ],
                        ),
                      ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () => _preview(a),
                                child: const Text('预览'),
                              ),
                              TextButton(
                                onPressed: () => _export(a),
                                child: const Text('导出'),
                              ),
                              TextButton(
                                onPressed: () => _remove(a),
                                child: const Text('删除',
                                    style:
                                        TextStyle(color: Color(0xFFFF3B30))),
                              ),
                            ],
                          ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _add() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final path = file.path;
    if (path == null) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('未能读取所选文件')));
      }
      return;
    }
    try {
      await ref.read(contractRepositoryProvider).addAttachment(
            contractId: widget.contractId,
            filePath: path,
            mimeType: await _detectMime(path, file.extension),
          );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('附件已添加')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  /// 预览：图片在应用内全屏查看；PDF/Office 走系统分享（导出原件）。
  Future<void> _preview(Attachment a) async {
    if (!isPreviewableImage(a.mimeType)) {
      await _export(a);
      return;
    }
    final file = File(a.filePath);
    if (!file.existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('附件文件已不存在，可能已被系统清理')));
      }
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: Column(
          children: [
            AppBar(
              title: Text(_fileName(a.filePath)),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                child: Center(child: Image.file(file)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 导出原件：通过系统分享面板发送原始文件（不上传云端，隐私本地处理）。
  Future<void> _export(Attachment a) async {
    final file = File(a.filePath);
    if (!file.existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('附件文件已不存在，可能已被系统清理')));
      }
      return;
    }
    try {
      await SharePlus.instance.share(ShareParams(
        files: [XFile(a.filePath, mimeType: a.mimeType)],
        subject: _fileName(a.filePath),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导出失败：$e')));
      }
    }
  }

  Future<void> _remove(Attachment a) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除附件'),
        content: Text('删除「${_fileName(a.filePath)}」？此操作不可撤销。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF3B30)),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(contractRepositoryProvider).removeAttachment(a.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  String _fileName(String path) => attachmentFileName(path);

  /// 读取文件头 16 字节判定 MIME（魔数优先，扩展名仅兜底）。
  ///
  /// 只读首个分块的前 16 字节，不把整个附件读进内存；读取失败回退扩展名。
  Future<String> _detectMime(String path, String? extension) async {
    try {
      final firstChunk = await File(path).openRead().take(1).first;
      return attachmentMimeFromBytes(
        firstChunk.length > 16 ? firstChunk.sublist(0, 16) : firstChunk,
        extension: extension,
      );
    } catch (_) {
      return attachmentMimeType(extension);
    }
  }
}

// ============ 通用分区卡 ============

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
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
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      );
}

class _EndedBanner extends StatelessWidget {
  const _EndedBanner();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: appPalette(context, PaletteSlot.chipBg),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          '该合同已结束：历史账单冻结只读，可随时查看；如需继续租住请创建新合同或续租。',
          style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
        ),
      );
}

// ============ 押金管理弹窗（sh-deposit） ============

class _DepositSheet extends ConsumerStatefulWidget {
  const _DepositSheet({required this.contract});

  final Contract contract;

  @override
  ConsumerState<_DepositSheet> createState() => _DepositSheetState();
}

class _DepositSheetState extends ConsumerState<_DepositSheet> {
  late DepositStatus _status;
  late final TextEditingController _depositAmount;
  DateTime? _paidDate;
  final _returned = TextEditingController();
  final _note = TextEditingController();

  static const _statusOptions = <DepositStatus>[
    DepositStatus.held,
    DepositStatus.partial,
    DepositStatus.returned,
    DepositStatus.disputed,
  ];

  @override
  void initState() {
    super.initState();
    _status = widget.contract.depositStatus == DepositStatus.none
        ? DepositStatus.held
        : widget.contract.depositStatus;
    _depositAmount = TextEditingController(
        text: (widget.contract.depositCents / 100).toString());
    _paidDate = widget.contract.depositPaidDate ?? widget.contract.startDate;
    _returned.text = widget.contract.depositReturnedCents == null
        ? ''
        : (widget.contract.depositReturnedCents! / 100).toString();
    _note.text = widget.contract.depositNote ?? '';
  }

  @override
  void dispose() {
    _depositAmount.dispose();
    _returned.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contract;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('押金管理',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('押金 ${formatCents(c.depositCents)}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _depositAmount,
                  enabled: false,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '押金金额（元）',
                    prefixText: '¥ ',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: _pickPaidDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: '缴纳日期'),
                    child: Text(
                        _paidDate == null ? '请选择' : _formatDate(_paidDate!)),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _editAmount,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('押金金额在编辑合同中修改'),
            ),
          ),
          const Text('当前状态',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in _statusOptions)
                ChoiceChip(
                  label: Text(_statusLabel(s)),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _returned,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true),
            decoration: const InputDecoration(
              labelText: '已退还金额（元）',
              hintText: '如退了 1000 填 1000',
              prefixText: '¥ ',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              hintText: '扣款说明，如「墙面损坏扣 200」',
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '💡 合同结束时 app 会主动提示登记押金退还',
            style: TextStyle(fontSize: 11, color: Color(0xFFAEAEB2)),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              child: const Text('保存'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final returned = double.tryParse(_returned.text) == null
        ? null
        : (double.tryParse(_returned.text)! * 100).round();
    try {
      await ref.read(contractRepositoryProvider).updateDeposit(
            contractId: widget.contract.id!,
            status: _status,
            returnedCents: returned,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            paidDate: _paidDate,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _pickPaidDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidDate ?? widget.contract.startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _paidDate = picked);
  }

  void _editAmount() {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.push('/contracts/${widget.contract.id}/edit');
  }

  String _statusLabel(DepositStatus s) => switch (s) {
        DepositStatus.held => '✅ 已交（我方已付给房东）',
        DepositStatus.partial => '🟡 部分退还',
        DepositStatus.returned => '💰 全额已退',
        DepositStatus.disputed => '❌ 未退（纠纷中）',
        DepositStatus.none => '未收取',
      };

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ============ 固定项启用弹窗（sh-fixedfee） ============

class _AddFeeSheet extends ConsumerStatefulWidget {
  const _AddFeeSheet({required this.contractId});

  final int contractId;

  @override
  ConsumerState<_AddFeeSheet> createState() => _AddFeeSheetState();
}

class _AddFeeSheetState extends ConsumerState<_AddFeeSheet> {
  String _name = '物业费';
  bool _showCustom = false;
  final _amount = TextEditingController(text: '120');
  final _custom = TextEditingController();

  static const _presetLabels = ['🏢 物业费', '🧹 清洁费', '🌐 网费'];
  static const _presetNames = ['物业费', '清洁费', '网费'];

  @override
  void dispose() {
    _amount.dispose();
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('启用固定费用项',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < _presetLabels.length; i++)
                ChoiceChip(
                  label: Text(_presetLabels[i]),
                  selected: !_showCustom && _name == _presetNames[i],
                  onSelected: (_) => setState(() {
                    _showCustom = false;
                    _name = _presetNames[i];
                    _custom.clear();
                  }),
                ),
              ChoiceChip(
                label: const Text('✏️ 自定义'),
                selected: _showCustom,
                onSelected: (_) => setState(() => _showCustom = true),
              ),
            ],
          ),
          if (_showCustom)
            TextField(
              controller: _custom,
              decoration: const InputDecoration(
                labelText: '项目名称',
                hintText: '如：停车费',
              ),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _amount,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: '每月金额（元）', prefixText: '¥ '),
          ),
          const SizedBox(height: 6),
          const Text(
            '💡 启用后自下一账期计入月账单；历史账单不回溯；关闭后同样自下期停止计费',
            style: TextStyle(fontSize: 11, color: Color(0xFFAEAEB2)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('确认启用'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _showCustom ? _custom.text.trim() : _name;
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请填写项目名称')));
      return;
    }
    final cents = yuanToCents(_amount.text);
    if (cents == null || cents <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请填写有效金额')));
      return;
    }
    final effective = await ref
        .read(contractRepositoryProvider)
        .nextPeriodStart(widget.contractId);
    await ref.read(contractRepositoryProvider).addFee(
          contractId: widget.contractId,
          name: name,
          amountCents: cents,
          effectiveFrom: effective,
        );
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$name 已启用：${formatCents(cents)}/月 · 自下期生效')));
    }
  }
}

// ============ 室友添加弹窗 ============

class _AddRoommateSheet extends ConsumerStatefulWidget {
  const _AddRoommateSheet({required this.contractId});

  final int contractId;

  @override
  ConsumerState<_AddRoommateSheet> createState() => _AddRoommateSheetState();
}

class _AddRoommateSheetState extends ConsumerState<_AddRoommateSheet> {
  final _name = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('添加室友',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
                labelText: '姓名/称呼', hintText: '如：小林'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
                labelText: '备注（可选）', hintText: '如：主卧 / 次卧'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                if (_name.text.trim().isEmpty) return;
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);
                final repo = ref.read(contractRepositoryProvider);
                final name = _name.text.trim();
                final note =
                    _note.text.trim().isEmpty ? null : _note.text.trim();
                await repo.addRoommate(
                  contractId: widget.contractId,
                  name: name,
                  note: note,
                );
                if (mounted) navigator.pop();
                messenger.showSnackBar(
                    const SnackBar(content: Text('室友已添加')));
              },
              child: const Text('添加'),
            ),
          ),
        ],
      ),
    );
  }
}

// ============ 调价弹窗（sh-price：自下期生效不回溯） ============

class _ChangePriceSheet extends ConsumerStatefulWidget {
  const _ChangePriceSheet({
    required this.contractId,
    required this.rentCents,
    required this.water,
    required this.elec,
  });

  final int contractId;
  final int rentCents;
  final double water;
  final double elec;

  @override
  ConsumerState<_ChangePriceSheet> createState() => _ChangePriceSheetState();
}

class _ChangePriceSheetState extends ConsumerState<_ChangePriceSheet> {
  late final TextEditingController _rent;
  late final TextEditingController _water;
  late final TextEditingController _elec;
  DateTime? _effective;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _rent = TextEditingController(
        text: (widget.rentCents / 100).toString());
    _water = TextEditingController(text: widget.water.toString());
    _elec = TextEditingController(text: widget.elec.toString());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final next = await ref
          .read(contractRepositoryProvider)
          .nextPeriodStart(widget.contractId);
      if (mounted) setState(() => _effective = next);
    });
  }

  @override
  void dispose() {
    _rent.dispose();
    _water.dispose();
    _elec.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('调价',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            _effective == null
                ? '加载生效日…'
                : '自 ${_effective!.year}-${_p(_effective!.month)}-${_p(_effective!.day)} 账期生效，历史账单不回溯',
            style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _rent,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '月租金（元）'),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _water,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: '水单价（元/m³）'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _elec,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: '电单价（元/kWh）'),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '保存中…' : '确认调价'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final rent = double.tryParse(_rent.text);
    if (rent == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(contractRepositoryProvider).changePrice(
            contractId: widget.contractId,
            rentCents: (rent * 100).round(),
            waterUnitPrice: double.tryParse(_water.text) ?? 0,
            elecUnitPrice: double.tryParse(_elec.text) ?? 0,
            effectiveFrom: _effective ?? DateTime.now(),
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('调价已保存，自下期账期生效')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _p(int n) => n.toString().padLeft(2, '0');
}

// ============ 续租弹窗 ============

class _RenewSheet extends ConsumerStatefulWidget {
  const _RenewSheet({required this.contract});

  final Contract contract;

  @override
  ConsumerState<_RenewSheet> createState() => _RenewSheetState();
}

class _RenewSheetState extends ConsumerState<_RenewSheet> {
  DateTime? _endDate;
  String? _preset;
  late final TextEditingController _rent;
  double _waterUnitPrice = 0;
  double _elecUnitPrice = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _endDate = _addCalendarMonths(widget.contract.endDate, 12);
    _preset = 'year';
    _rent = TextEditingController(
        text: (widget.contract.monthlyRentCents / 100).toString());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final id = widget.contract.id;
      if (id == null) return;
      final price =
          await ref.read(contractRepositoryProvider).currentPrice(id);
      if (!mounted) return;
      setState(() {
        _waterUnitPrice = price?.waterUnitPrice ?? 0;
        _elecUnitPrice = price?.elecUnitPrice ?? 0;
      });
    });
  }

  @override
  void dispose() {
    _rent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contract;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('调整租期',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            '调整后账期自动重新对齐',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: const InputDecoration(labelText: '开始日期'),
            child: Text(_formatDate(c.startDate)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration:
                        const InputDecoration(labelText: '结束日期（可空）'),
                    child: Text(
                        _endDate == null ? '未设置' : _formatDate(_endDate!)),
                  ),
                ),
              ),
              if (_endDate != null)
                IconButton(
                  tooltip: '清空结束日期',
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => setState(() {
                    _endDate = null;
                    _preset = 'custom';
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('续租：更新结束日期',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('续 1 年'),
                selected: _preset == 'year',
                onSelected: (_) => setState(() {
                  _endDate = _addCalendarMonths(c.endDate, 12);
                  _preset = 'year';
                }),
              ),
              ChoiceChip(
                label: const Text('续半年'),
                selected: _preset == 'half',
                onSelected: (_) => setState(() {
                  _endDate = _addCalendarMonths(c.endDate, 6);
                  _preset = 'half';
                }),
              ),
              ChoiceChip(
                label: const Text('自定义'),
                selected: _preset == 'custom',
                onSelected: (_) => setState(() => _preset = 'custom'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '💡 缩短租期时，已生成的未来账单将被收回重算；到期提醒随新日期重排',
            style: TextStyle(fontSize: 11, color: Color(0xFFAEAEB2)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _rent,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: '续租月租金（元，改价则自续租日生效）'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '保存中…' : '保存'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final c = widget.contract;
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? c.endDate,
      firstDate: c.startDate,
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
        _preset = 'custom';
      });
    }
  }

  Future<void> _save() async {
    final c = widget.contract;
    final id = c.id;
    if (id == null) return;
    if (_endDate == null) {
      _showMessage('请选择结束日期');
      return;
    }
    final rent = double.tryParse(_rent.text);
    if (rent == null) {
      _showMessage('请填写有效月租金');
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(contractRepositoryProvider);
      await repo.adjustTerm(
        contractId: id,
        startDate: c.startDate,
        endDate: _endDate!,
      );
      final rentCents = (rent * 100).round();
      if (rentCents != c.monthlyRentCents) {
        await repo.changePrice(
          contractId: id,
          rentCents: rentCents,
          waterUnitPrice: _waterUnitPrice,
          elecUnitPrice: _elecUnitPrice,
          effectiveFrom: c.endDate.add(const Duration(days: 1)),
        );
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('租期已调整 · 账期与提醒已重排')));
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text)));
    }
  }

  /// 按自然月顺延，月末日期自动收敛到目标月最后一天（不按固定天数计算）。
  DateTime _addCalendarMonths(DateTime base, int months) {
    final total = base.month - 1 + months;
    final year = base.year + total ~/ 12;
    final month = total % 12 + 1;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final day = base.day > daysInMonth ? daysInMonth : base.day;
    return DateTime(year, month, day, base.hour, base.minute, base.second,
        base.millisecond, base.microsecond);
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ============ 交租日修改弹窗（sh-payday：下期起生效） ============

class _PaydaySheet extends ConsumerStatefulWidget {
  const _PaydaySheet({required this.contractId, required this.paymentDay});

  final int contractId;
  final int paymentDay;

  @override
  ConsumerState<_PaydaySheet> createState() => _PaydaySheetState();
}

class _PaydaySheetState extends ConsumerState<_PaydaySheet> {
  late int _paymentDay;
  DateTime? _effectiveFrom;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _paymentDay = widget.paymentDay;
    _resolveEffectiveFrom();
  }

  Future<void> _resolveEffectiveFrom() async {
    try {
      final period = await ref
          .read(billingRepositoryProvider)
          .currentPeriod(widget.contractId);
      // 有账期取期末+1天；无账期（含查询异常）统一退化为「明天 00:00」
      if (mounted) setState(() => _effectiveFrom = nextEffectiveDate(period?.periodEnd));
    } catch (_) {
      if (mounted) setState(() => _effectiveFrom = nextEffectiveDate(null));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('修改交租日',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('从下一个账期起生效',
              style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
          const SizedBox(height: 12),
          PaymentDayPicker(
            value: _paymentDay,
            onChanged: (d) => setState(() => _paymentDay = d),
          ),
          const SizedBox(height: 12),
          Text(
            _effectiveFrom == null
                ? '正在计算生效日…'
                : '自 ${_formatDate(_effectiveFrom!)} 起生效',
            style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 8),
          const Text(
            '💡 已生成的账单保持不变，自下期起改，提醒重排',
            style: TextStyle(fontSize: 11, color: Color(0xFFAEAEB2)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed:
                      _saving || _effectiveFrom == null ? null : _save,
                  child: Text(_saving ? '保存中…' : '保存'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final effectiveFrom = _effectiveFrom;
    if (effectiveFrom == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(contractRepositoryProvider).changePaymentDay(
            contractId: widget.contractId,
            paymentDay: _paymentDay,
            effectiveFrom: effectiveFrom,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('交租日已修改，自下期账期生效')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ============ 结束合同弹窗（sh-endcontract：冻结+押金结算） ============

class _EndSheet extends ConsumerStatefulWidget {
  const _EndSheet({required this.contract});

  final Contract contract;

  @override
  ConsumerState<_EndSheet> createState() => _EndSheetState();
}

class _EndSheetState extends ConsumerState<_EndSheet> {
  late DepositStatus _deposit;
  final _returned = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _deposit = DepositStatus.returned;
    _returned.text = (widget.contract.depositCents / 100).toString();
  }

  @override
  void dispose() {
    _returned.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contract;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('结束合同',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFF3B30))),
          const SizedBox(height: 6),
          const Text(
            '结束后：不再生成新账期，历史账单冻结只读，本操作不可撤销。',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
          const SizedBox(height: 12),
          const Text('押金结算',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in const [
                DepositStatus.returned,
                DepositStatus.partial,
                DepositStatus.disputed,
                DepositStatus.held,
              ])
                ChoiceChip(
                  label: Text(s.label),
                  selected: _deposit == s,
                  onSelected: (_) => setState(() {
                    _deposit = s;
                    if (s == DepositStatus.returned) {
                      _returned.text = (c.depositCents / 100).toString();
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_deposit != DepositStatus.held)
            TextField(
              controller: _returned,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: '已退还押金（元）'),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
                labelText: '结算备注（可选）', hintText: '如「墙面损坏扣 200」'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF3B30)),
              onPressed: _saving ? null : _confirm,
              child: Text(_saving ? '处理中…' : '确认结束合同'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final returned = double.tryParse(_returned.text) == null
          ? null
          : (double.tryParse(_returned.text)! * 100).round();
      await ref.read(contractRepositoryProvider).endContract(
            contractId: widget.contract.id!,
            depositStatus: _deposit,
            depositReturnedCents: returned,
            depositNote: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      // 结束后合同不再生成账期，必须清掉该合同所有 pending 提醒，
      // 否则已结束合同仍会在交租日照常提醒。
      final granted = await NotificationService.instance.hasPermission();
      await rescheduleReminders(
        db: ref.read(appDatabaseProvider),
        billing: ref.read(billingRepositoryProvider),
        reminder: ref.read(reminderRepositoryProvider),
        granted: granted,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('合同已结束，历史账单冻结只读')));
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
