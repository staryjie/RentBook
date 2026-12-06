/// 首页 Dashboard —— 当前合同卡 + 交租倒计时 + 本月水电速览（M3 接真实预估）
///
/// 对应原型 s-home：hero 合同卡（租期/月租/交租日）、due-strip 倒计时条、
/// 本月水电速览（读数未录时显示近 3 期均值预估）、待办卡。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/palette.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('RentBook')),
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
            const Text('创建第一份合同，开始记录房租水电',
                style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
            const SizedBox(height: 20),
            FilledButton(onPressed: onCreate, child: const Text('＋ 创建合同')),
          ],
        ),
      );
}

/// hero 合同卡：渐变蓝底 + 交租倒计时条（原型 due-strip 三栏结构）
///
/// M2：右栏接真实账期数据——已生成账单显示应付金额，未计费显示「约 ¥x · 预估」。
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
      onTap: () => GoRouter.of(context).go('/contracts/${contract.id}'),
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
          Row(
            children: [
              const Text('🏠', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  contract.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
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
          const SizedBox(height: 10),
          Text(
            '月租 ${formatCents(contract.monthlyRentCents)} · '
            '交租日每月 ${contract.paymentDay} 号',
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 14),
          // 交租倒计时条：图标 + 两行文案 + 右侧账单状态（原型定稿三栏结构）
          FutureBuilder<BillView?>(
            future: _dueBillOfCurrentPeriod(repo),
            builder: (context, snap) {
              final billView = snap.data;
              final billed = billView != null; // 账期已生成账单 = 已计费
              final estimateFuture =
                  billed ? Future<EstimateResult?>.value() : repo.estimateCurrent(contract.id!);
              return FutureBuilder<EstimateResult?>(
                future: estimateFuture,
                builder: (context, est) {
                  final estimate = est.data;
                  final right = billed
                      ? formatCents(billView.bill.totalCents)
                      : (estimate == null
                          ? '—'
                          : '约 ${formatCents(estimate.totalCents)}');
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
                          child: const Text('⏰', style: TextStyle(fontSize: 20)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '距离下次交租 · ${nextPay.month}月账单',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.85),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                days == 0 ? '今天到期' : '还有 $days 天',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              billed ? '本期账单' : '预估 · 未计费',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withOpacity(0.75),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              right,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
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

/// 本月水电速览卡（原型「本月水电」卡还原）：
/// 当前账期未计费 → 近 3 期均值预估；已计费 → 显示账单实际水电金额。
class _UtilityOverviewCard extends ConsumerWidget {
  const _UtilityOverviewCard({required this.contractId});

  final int contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(billingRepositoryProvider);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: FutureBuilder<_UtilityOverview?>(
        future: _load(repo),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 56,
              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            );
          }
          final data = snap.data;
          if (data == null) return const SizedBox.shrink();
          final billed = data.bill != null;
          String waterText, elecText;
          if (billed) {
            waterText = formatCents(data.bill!.bill.waterCents);
            elecText = formatCents(data.bill!.bill.elecCents);
          } else {
            final est = data.estimate;
            waterText = est?.waterCents == null ? '—' : '≈${formatCents(est!.waterCents!)}';
            elecText = est?.elecCents == null ? '—' : '≈${formatCents(est!.elecCents!)}';
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('本月水电', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  Text(
                    billed ? '已计费' : '读数未录 · 均值预估',
                    style: TextStyle(
                      fontSize: 11,
                      color: billed ? RentBookColors.green : appPalette(context, PaletteSlot.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _metric(context, '💧 水费', waterText, RentBookColors.water)),
                  Expanded(child: _metric(context, '⚡ 电费', elecText, RentBookColors.elec)),
                ],
              ),
              if (!billed) ...[
                const SizedBox(height: 8),
                const Text(
                  '录读数后自动替换为精确账单金额',
                  style: TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
                ),
              ],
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
    final estimate = bill != null ? null : await repo.estimateCurrent(contractId);
    return _UtilityOverview(bill: bill, estimate: estimate);
  }

  Widget _metric(BuildContext context, String label, String value, Color color) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF666F7D))),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      );
}

/// 速览卡数据
class _UtilityOverview {
  const _UtilityOverview({this.bill, this.estimate});

  final BillView? bill;
  final EstimateResult? estimate;
}
