/// 交租日选择器 —— 常用天数快捷 chip + 完整 1~28/月末下拉（F-07）。
///
/// 两处复用：合同编辑（新建态）与合同详情「修改交租日」弹窗。
/// 月末统一存 31，由 billing_engine 在小月收敛到当月最后一天。
library;

import 'package:flutter/material.dart';

import '../../domain/contract.dart' show paymentDayOptions;

class PaymentDayPicker extends StatelessWidget {
  const PaymentDayPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;

  /// 快捷档位（原型里已有的 1/15/20，补 5/10/25 方便常见场景）
  static const List<int> quickDays = <int>[1, 5, 10, 15, 20, 25, 31];

  @override
  Widget build(BuildContext context) {
    final inQuick = quickDays.contains(value);
    return InputDecorator(
      decoration: const InputDecoration(labelText: '交租日（每月）'),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final d in quickDays)
            ChoiceChip(
              label: Text(d == 31 ? '月末' : '$d日'),
              selected: value == d,
              onSelected: (_) => onChanged(d),
            ),
          const SizedBox(width: 2),
          DropdownButton<int>(
            value: inQuick ? null : value,
            hint: const Text('其他日'),
            isDense: true,
            // F40：31 个候选（1~28 + 月末）默认会撑满整屏，
            // 限制菜单最大高度≈6 行，超出的滚动查看
            menuMaxHeight: 280,
            itemHeight: 48, // Flutter 要求 >= kMinInteractiveDimension(48)
            items: [
              for (final d in paymentDayOptions)
                DropdownMenuItem<int>(
                  value: d,
                  child: Text(d == 31 ? '月末（31）' : '$d 日'),
                ),
            ],
            onChanged: (d) {
              if (d != null) onChanged(d);
            },
          ),
        ],
      ),
    );
  }
}
