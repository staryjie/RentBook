/// 交租日选择器 widget 测试（F-07）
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

    // 下拉完整候选：2 日（快捷档位之外）
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 日').last);
    await tester.pumpAndSettle();
    expect(picked, 2);
  });
}
