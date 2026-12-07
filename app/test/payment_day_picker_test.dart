/// 交租日选择器 widget 测试（F-07 / F41）
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/ui/contract/payment_day_picker.dart';

void main() {
  testWidgets('默认提供 1/5/10/15/20/25/月末 快捷档位，可选任意天数', (tester) async {
    var picked = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PaymentDayPicker(
          value: 15,
          onChanged: (d) => picked = d,
        ),
      ),
    ));
    for (final label in ['1日', '5日', '10日', '15日', '20日', '25日', '月末']) {
      expect(find.text(label), findsOneWidget, reason: '缺少快捷档位 $label');
    }
    await tester.tap(find.text('25日'));
    expect(picked, 25);

    // F41：点「其他日」弹出菜单，菜单含 1~28 + 月末，选 2 日
    await tester.tap(find.text('其他日'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 日').last);
    await tester.pumpAndSettle();
    expect(picked, 2);
  });

  testWidgets('F41：其他日菜单在按钮上方展开（底边 <= 按钮顶部），不遮挡下方按钮', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.only(top: 360), // 按钮放在屏幕中下部
          child: PaymentDayPicker(value: 15, onChanged: (_) {}),
        ),
      ),
    ));
    final buttonCenter = tester.getTopLeft(find.text('其他日'));
    await tester.tap(find.text('其他日'));
    await tester.pumpAndSettle();

    // 菜单出现后，取第一项（1 日）的位置应低于按钮顶部（即在按钮上方展开）
    final firstItemCenter = tester.getCenter(find.text('1 日').last);
    expect(firstItemCenter.dy, lessThan(buttonCenter.dy),
        reason: '菜单应在按钮上方展开，避免遮挡下方按钮');
  });
}
