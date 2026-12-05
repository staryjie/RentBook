/// 合同详情 —— 概览（M1：读概览，管理入口 M2 接入）
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../domain/contract.dart';
import '../../providers/providers.dart';

/// 合同详情页（/contracts/:id）
class ContractDetailPage extends ConsumerWidget {
  const ContractDetailPage({required this.id, super.key});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('合同详情')),
      body: FutureBuilder(
        future: db.getContract(id),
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
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🏠', style: TextStyle(fontSize: 24)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(c.title,
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      if (c.address.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(c.address,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF8E8E93))),
                      ],
                      const Divider(height: 24),
                      _kv('月租金', formatCents(c.monthlyRentCents)),
                      _kv('押金', formatCents(c.depositCents)),
                      _kv(
                        '租期',
                        '${c.startDate.year}-${c.startDate.month}-${c.startDate.day}'
                        ' ~ ${c.endDate.year}-${c.endDate.month}-${c.endDate.day}',
                      ),
                      _kv('交租日', '每月 ${c.paymentDay} 号'),
                      _kv('状态', c.status.label),                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(fontSize: 14, color: Color(0xFF8E8E93))),
            Text(v, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
