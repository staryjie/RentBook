/// 交租日选择器 —— 常用天数快捷 chip + 完整 1~28/月末菜单（F-07）。
///
/// 两处复用：合同编辑（新建态）与合同详情「修改交租日」弹窗。
/// 月末统一存 31，由 billing_engine 在小月收敛到当月最后一天。
/// F41：「其他日」菜单在按钮**上方**展开，避免向下遮挡页面下方按钮。
library;

import 'package:flutter/material.dart';

import '../../domain/contract.dart' show paymentDayOptions;

class PaymentDayPicker extends StatefulWidget {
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
  State<PaymentDayPicker> createState() => _PaymentDayPickerState();
}

class _PaymentDayPickerState extends State<PaymentDayPicker> {
  /// 菜单最大高度：31 个候选滚动查看，约 5~6 行
  static const double _menuMaxHeight = 280;

  final GlobalKey _otherButtonKey = GlobalKey();

  Future<void> _openOtherDays() async {
    final box = _otherButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !mounted) return;
    final topLeft = box.localToGlobal(Offset.zero);
    // F41：菜单底边贴住按钮顶部 → 在按钮上方展开，不遮挡下方按钮
    final rect = RelativeRect.fromLTRB(
      topLeft.dx,
      topLeft.dy - _menuMaxHeight,
      topLeft.dx + box.size.width,
      topLeft.dy,
    );
    final picked = await showMenu<int>(
      context: context,
      position: rect,
      constraints: const BoxConstraints(maxHeight: _menuMaxHeight),
      items: [
        for (final d in paymentDayOptions)
          PopupMenuItem<int>(
            value: d,
            height: 48,
            child: Text(d == 31 ? '月末（31）' : '$d 日'),
          ),
      ],
    );
    if (picked != null && mounted) widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final inQuick = PaymentDayPicker.quickDays.contains(widget.value);
    return InputDecorator(
      decoration: const InputDecoration(labelText: '交租日（每月）'),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final d in PaymentDayPicker.quickDays)
            ChoiceChip(
              label: Text(d == 31 ? '月末' : '$d日'),
              selected: widget.value == d,
              onSelected: (_) => widget.onChanged(d),
            ),
          const SizedBox(width: 2),
          InkWell(
            key: _otherButtonKey,
            onTap: _openOtherDays,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    inQuick ? '其他日' : '${widget.value}日',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
