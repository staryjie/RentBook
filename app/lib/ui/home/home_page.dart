/// 首页 Dashboard —— 对齐原型 s-home 完整结构
///
/// 原型结构：nav(RentBook + ＋录读数) → hero 合同卡（h1 当前合同·标题 /
/// h2 大字月租 / h3 交租日·押金行 / due-strip 三行倒计时：距离X月账单·还有N天·
/// 预估约¥x）→ 本月水电卡（账期副标题 + 水电两格 + 预估合计行 + 小字说明）→
/// 待办卡（📝 录入本期读数 + 异常提示）→ 补录引导卡（📥）→ 最近账单卡（横向 4 格）。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
import '../../data/app_database.dart';
import '../../data/billing_repository.dart';
import '../../domain/billing_engine.dart';
import '../../domain/contract.dart';
import '../../providers/providers.dart';

/// 首页
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contracts = ref.watch(contractsProvider);
    final bills = ref.watch(billsProvider(null));
    return Scaffold(
      appBar: AppBar(
        title: const Text('RentBook'),
        actions: [
          // 原型 nav 右上「＋ 录读数」：只要存在进行中合同就常驻显示。
          // 此前仅在存在待交/逾期账单时才出现，导致「刚创建合同、还没生成
          // 待交账单」或「账单已交」时入口消失（用户反馈），改为按合同判断。
          contracts.when(
            data: (list) {
              final active = list.where((c) => c.status == ContractStatus.active);
              if (active.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: TextButton(
                  onPressed: () =>
                      context.push('/bills/meter/${active.first.id}'),
                  child: const Text('＋ 录读数'),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: contracts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败：$e')),
        data: (list) {
          final active =
              list.where((c) => c.status == ContractStatus.active).toList();
          if (active.isEmpty) {
            return _EmptyHome(onCreate: () => context.push('/contracts/new'));
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final c in active) ...[
                _HeroCard(contract: c),
                _UtilityOverviewCard(contractId: c.id!),
                _TodoCard(contractId: c.id!),
                if (bills.maybeWhen(
                  data: (list) => list.length < 3,
                  orElse: () => false,
                ))
                  const _ImportGuideCard(),
                _RecentBillsCard(bills: bills.asData?.value ?? const []),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// 空态：还没有合同 → 引导创建
class _EmptyHome extends StatelessWidget {
  const _EmptyHome({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏠', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            const Text('还没有合同',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('创建第一份合同，开始记录房租水电',
                style: TextStyle(
                    fontSize: 13,
                    color: appPalette(context, PaletteSlot.textSecondary))),
            const SizedBox(height: 20),
            FilledButton(onPressed: onCreate, child: const Text('＋ 创建合同')),
          ],
        ),
      );
}

/// 通用白卡容器（原型 .card：14 圆角 + 15px padding）
class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: appPalette(context, PaletteSlot.card),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
    // 有 onTap 才包手势层：此前收了 onTap 参数却没用，导致待办卡、
    // 补录引导卡点了没反应（用户反馈）。无 onTap 的卡片保持原样不受影响。
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: card,
    );
  }
}

/// 卡片标题（原型 h3：15px 加粗 + 可选 sub 小字）
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text, {this.sub});

  final String text;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final ink2 = appPalette(context, PaletteSlot.textSecondary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(text,
            style:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        if (sub != null) ...[
          const SizedBox(width: 6),
          Expanded(
            child: Text(sub!,
                style: TextStyle(fontSize: 11, color: ink2),
                overflow: TextOverflow.ellipsis,
                maxLines: 1),
          ),
        ],
      ],
    );
  }
}

/// hero 合同卡（原型 .hero）：h1 当前合同·标题 / h2 大字月租 / h3 押金行 /
/// due-strip 三行倒计时（无右侧金额列，金额合并进第三行文案）。
class _HeroCard extends ConsumerWidget {
  const _HeroCard({required this.contract});

  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(billingRepositoryProvider);
    final now = DateTime.now();
    final next = contract.nextPaymentDate(now);
    final nextPay = next.$1;
    final days = next.$2;
    final leftDays = contract.daysUntilEnd(now);

    return InkWell(
      onTap: () => context.push('/contracts/${contract.id}'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [RentBookColors.primaryLight, RentBookColors.primary],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // h1 当前合同 · 标题 + 剩余天数徽标
            Row(
              children: [
                Expanded(
                  child: Text(
                    '当前合同 · ${contract.title}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.92),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  leftDays > 0 ? '剩 $leftDays 天' : '已到期',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // h2 大字月租
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: formatCents(contract.monthlyRentCents),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  TextSpan(
                    text: ' /月',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // h3 交租日 · 押金行
            Text(
              '每月 ${contract.paymentDay} 日交租 · 押金 ${formatCents(contract.depositCents)}',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            const SizedBox(height: 14),
            // due-strip：三行倒计时（原型：无右侧金额列，预估额并入第三行文案）
            FutureBuilder<BillView?>(
              future: _dueBillOfCurrentPeriod(repo),
              builder: (context, snap) {
                final billView = snap.data;
                final billed = billView != null;
                final estimateFuture = billed
                    ? Future<EstimateResult?>.value()
                    : repo.estimateCurrent(contract.id!);
                return FutureBuilder<EstimateResult?>(
                  future: estimateFuture,
                  builder: (context, est) {
                    final estimate = est.data;
                    final String t3;
                    if (billed) {
                      t3 = '本期应付 ${formatCents(billView.bill.totalCents)}';
                    } else if (estimate != null && estimate.hasUtilityEstimate) {
                      t3 = '预估约 ${formatCents(estimate.totalCents)}'
                          '（根据历史水电读数计算）';
                    } else {
                      t3 = '预估约 ${formatCents(estimate?.totalCents ?? contract.monthlyRentCents)}'
                          ' · 水电未录';
                    }
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.25),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child:
                                const Text('⏰', style: TextStyle(fontSize: 20)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '距离 ${nextPay.month}月账单',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white.withOpacity(0.85),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '还有 ',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white.withOpacity(0.9),
                                        ),
                                      ),
                                      TextSpan(
                                        text: days == 0 ? '今天' : '$days',
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                      TextSpan(
                                        text: days == 0 ? '' : ' 天',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white.withOpacity(0.9),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t3,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.75),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 当前账期的已生成账单（未生成 → null → UI 走预估）
  Future<BillView?> _dueBillOfCurrentPeriod(BillingRepository repo) async {
    final period = await repo.currentPeriod(contract.id!);
    if (period == null) return null;
    final bill = await repo.getBillViewByPeriod(period.id);
    return bill;
  }
}

/// 本月水电速览卡（原型：账期副标题 + 水电两格 + 预估合计行 + 小字说明）。
/// 当前账期未计费 → 近 3 期均值预估；已计费 → 显示账单实际水电金额。
class _UtilityOverviewCard extends ConsumerWidget {
  const _UtilityOverviewCard({required this.contractId});

  final int contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(billingRepositoryProvider);
    final ink2 = appPalette(context, PaletteSlot.textSecondary);
    return _Card(
      child: FutureBuilder<_UtilityOverview?>(
        future: _load(repo),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 56,
              child: Center(
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))),
            );
          }
          final data = snap.data;
          if (data == null) return const SizedBox.shrink();
          final billed = data.bill != null;
          final bg = appPalette(context, PaletteSlot.subgroup);
          final period = data.period!;
          String waterText, elecText, waterSub = '', elecSub = '';
          if (billed) {
            waterText = formatCents(data.bill!.bill.waterCents);
            elecText = formatCents(data.bill!.bill.elecCents);
          } else {
            final est = data.estimate;
            waterText = est?.waterCents == null
                ? '—'
                : '≈${formatCents(est!.waterCents!)}';
            elecText = est?.elecCents == null
                ? '—'
                : '≈${formatCents(est!.elecCents!)}';
            waterSub = est == null || est.waterCents == null ? '' : '均值预估';
            elecSub = est == null || est.elecCents == null ? '' : '均值预估';
          }
          final total = billed
              ? data.bill!.bill.waterCents + data.bill!.bill.elecCents
              : (data.estimate?.waterCents ?? 0) + (data.estimate?.elecCents ?? 0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(
                '本月水电',
                sub: '账期 '
                    '${period.periodStart.month}.${period.periodStart.day}'
                    ' ~ ${period.periodEnd.month}.${period.periodEnd.day}'
                    ' · ${billed ? "已计费" : "读数未录，下为均值预估"}',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _metric(context, '💧 水费（${billed ? "实际" : "预估"}）',
                        waterText, waterSub, RentBookColors.water, bg),
                  ),
                  Expanded(
                    child: _metric(context, '⚡ 电费（${billed ? "实际" : "预估"}）',
                        elecText, elecSub, RentBookColors.elec, bg),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('水电${billed ? "合计" : "预估合计"}',
                      style: TextStyle(fontSize: 13, color: ink2)),
                  Text(
                    '${billed ? "" : "≈ "}${formatCents(total)}',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: RentBookColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                billed
                    ? '生成账单时自动重算 · 调整读数后立即生效'
                    : '录读数后替换为精确账单金额 · 生成账单时自动重算',
                style: TextStyle(fontSize: 12, color: ink2),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 组装卡数据：当前账期账单（可能为 null）+ 未计费预估
  Future<_UtilityOverview?> _load(BillingRepository repo) async {
    final period = await repo.currentPeriod(contractId);
    if (period == null) return null;
    final bill = await repo.getBillViewByPeriod(period.id);
    final estimate =
        bill != null ? null : await repo.estimateCurrent(contractId);
    return _UtilityOverview(
        bill: bill, estimate: estimate, period: period);
  }

  /// 单格指标（原型 stat-card：k 标签 12px / v 值 15px 加粗 + sub 小字）
  Widget _metric(BuildContext context, String label, String value,
          String sub, Color color, Color bg) =>
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: appPalette(context, PaletteSlot.textTertiary))),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color)),
                if (sub.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Text(sub,
                      style: TextStyle(
                          fontSize: 10,
                          color: appPalette(context, PaletteSlot.textSecondary))),
                ],
              ],
            ),
          ],
        ),
      );
}

/// 待办卡（原型「📝 待办：录入本期读数」）：账期到期提示 + 拍照水印说明 +
/// 异常提示行（上月电用量 > 前月 × 1.5 时显示）。点击 → 录读数页。
class _TodoCard extends ConsumerWidget {
  const _TodoCard({required this.contractId});

  final int contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(billingRepositoryProvider);
    final ink2 = appPalette(context, PaletteSlot.textSecondary);
    return _Card(
      onTap: () => context.push('/bills/meter/$contractId'),
      child: FutureBuilder<_TodoInfo?>(
        future: _load(repo),
        builder: (context, snap) {
          final info = snap.data;
          if (info == null) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('📝 待办：录入本期读数'),
              const SizedBox(height: 6),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text:
                          '${info.month}月账期将于 ${_md(info.due)} 到期（还有 ${info.daysLeft} 天）',
                      style: TextStyle(fontSize: 13, color: ink2)),
                  const TextSpan(text: '\n'),
                  TextSpan(
                      text: '支持拍照自动叠加时间水印',
                      style: TextStyle(fontSize: 13, color: ink2)),
                ]),
                style: const TextStyle(height: 1.6),
              ),
              if (info.anomalyPct != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: appPalette(context, PaletteSlot.badgeOrangeBg),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '💡 上月用电比前月高 ${info.anomalyPct}%，录入时留意',
                    style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.chipText)),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<_TodoInfo?> _load(BillingRepository repo) async {
    final period = await repo.currentPeriod(contractId);
    if (period == null) return null;
    final daysLeft = period.dueDate.difference(DateTime.now()).inDays;
    if (daysLeft < 0) return null;
    // 近两期电用量 → 异常提示（>×1.5 时显示百分比）
    int? anomalyPct;
    final elec = await repo.latestMeter(contractId, MeterKind.electricity);
    if (elec != null) {
      final last = billableUsage(elec.reading, elec.newMeterBase ?? elec.previousReading);
      final prevRow = await _prevElec(repo, contractId, elec.id);
      if (prevRow != null) {
        final prev = billableUsage(
            prevRow.reading, prevRow.newMeterBase ?? prevRow.previousReading);
        if (prev > 0 && last > prev * 1.5) {
          anomalyPct = (((last - prev) / prev) * 100).round();
        }
      }
    }
    return _TodoInfo(
      month: period.periodEnd.month,
      due: period.dueDate,
      daysLeft: daysLeft,
      anomalyPct: anomalyPct,
    );
  }

  /// 电表倒数第二条抄表（id 之前最近一条）
  Future<MeterEvent?> _prevElec(
      BillingRepository repo, int contractId, int beforeId) async {
    return repo.meterBefore(contractId, MeterKind.electricity, beforeId);
  }
  String _md(DateTime d) => '${d.month}-${d.day.toString().padLeft(2, '0')}';
}

/// 补录引导卡（原型「📥 补录历史账单」）→ 导入分流页
class _ImportGuideCard extends StatelessWidget {
  const _ImportGuideCard();

  @override
  Widget build(BuildContext context) {
    final ink2 = appPalette(context, PaletteSlot.textSecondary);
    return _Card(
      onTap: () => context.push('/import'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('📥 补录历史账单'),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: '刚用上 RentBook？把旧账导入，统计趋势才完整\n'),
              TextSpan(
                  text: '支持 CSV 文件映射导入或手动逐条补录',
                  style: TextStyle(fontSize: 13, color: ink2)),
            ]),
            style: TextStyle(fontSize: 13, color: ink2, height: 1.6),
          ),
        ],
      ),
    );
  }
}

/// 最近账单卡（原型：横向滚动 4 格小卡 = 月份/金额/状态徽章）
class _RecentBillsCard extends StatelessWidget {
  const _RecentBillsCard({required this.bills});

  final List<BillView> bills;

  @override
  Widget build(BuildContext context) {
    if (bills.isEmpty) return const SizedBox.shrink();
    final recent = bills.take(4).toList();
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle('最近账单'),
          const SizedBox(height: 10),
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recent.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final b = recent[i];
                final meta = _statusMeta(context, b.displayStatus);
                return Container(
                  width: 122,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: appPalette(context, PaletteSlot.subgroup),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${b.periodEnd.month}月账单',
                        style: TextStyle(
                            fontSize: 12,
                            color: appPalette(context, PaletteSlot.textTertiary)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatCents(b.bill.totalCents),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: meta.$2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(meta.$1,
                            style: TextStyle(
                                fontSize: 10, color: meta.$3)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 状态徽章三元组（文案 / 背景色 / 前景色）——与原型 meta 映射对齐
(String, Color, Color) _statusMeta(BuildContext context, BillDbStatus s) {
  switch (s) {
    case BillDbStatus.paid:
      return (
        '已交',
        appPalette(context, PaletteSlot.badgeGreenBg),
        RentBookColors.green,
      );
    case BillDbStatus.pending:
      return (
        '待交',
        appPalette(context, PaletteSlot.badgeOrangeBg),
        RentBookColors.elec,
      );
    case BillDbStatus.overdue:
      return (
        '逾期',
        appPalette(context, PaletteSlot.badgeRedBg),
        const Color(0xFFE05252),
      );
    case BillDbStatus.upcoming:
      return (
        '未计费',
        appPalette(context, PaletteSlot.badgeGreyBg),
        appPalette(context, PaletteSlot.textSecondary),
      );
  }
}

/// 待办卡信息
class _TodoInfo {
  const _TodoInfo({
    required this.month,
    required this.due,
    required this.daysLeft,
    this.anomalyPct,
  });

  final int month;
  final DateTime due;
  final int daysLeft;
  final int? anomalyPct;
}

/// 速览卡数据
class _UtilityOverview {
  const _UtilityOverview({this.bill, this.estimate, this.period});

  final BillView? bill;
  final EstimateResult? estimate;
  final dynamic period;
}
