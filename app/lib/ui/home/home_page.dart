/// 首页 Dashboard —— 当前合同卡 + 交租倒计时 + 快捷入口（M1 静态还原）
///
/// 对应原型 s-home：hero 合同卡（租期/月租/交租日）、due-strip 倒计时条、
/// 本月水电速览（读数未录时显示均值预估）、待办卡。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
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
              _HeroCard(contract: active.first),
              for (final c in active.skip(1)) _HeroCard(contract: c),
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
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.contract});

  final Contract contract;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = contract.nextPaymentDate(now);
    final nextPay = next.$1;
    final days = next.$2;
    final leftDays = contract.daysUntilEnd(now);
    return Container(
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
          // 交租倒计时条：图标 + 两行文案 + 右侧状态（原型定稿三栏结构）
          Container(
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
                      '读数未录',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.75),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '待计费',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
