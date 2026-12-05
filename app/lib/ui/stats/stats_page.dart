/// 统计页 —— 三图 + 统计卡（M2 实现，M1 骨架占位）
library;

import 'package:flutter/material.dart';

/// 统计 Tab
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('统计')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('📊', style: TextStyle(fontSize: 52)),
              SizedBox(height: 12),
              Text('暂无统计数据', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Text(
                'M4 实现：堆叠柱状 + 水电折线 + 饼图\n（fl_chart，结构见原型 s-stats）',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93), height: 1.6),
              ),
            ],
          ),
        ),
      );
}
