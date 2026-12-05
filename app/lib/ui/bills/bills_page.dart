/// 账单页 —— 按账期倒序 + 状态徽章 + 筛选（M1 骨架：空态 + 设计稿说明）
library;

import 'package:flutter/material.dart';

/// 账单 Tab
class BillsPage extends StatelessWidget {
  const BillsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('账单')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🧾', style: TextStyle(fontSize: 52)),
              SizedBox(height: 12),
              Text('暂无账单', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Text(
                'M2 实现：账期引擎 + 抄表录入 + 账单生成\n（结构见原型 s-bills）',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93), height: 1.6),
              ),
            ],
          ),
        ),
      );
}
