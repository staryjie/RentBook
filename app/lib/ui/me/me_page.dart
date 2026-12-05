/// 我的页 —— 提醒/导入/备份/关于入口（M1 骨架）
library;

import 'package:flutter/material.dart';

/// 我的 Tab
class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('我的')),
        body: ListView(
          children: const [
            _Group(title: '提醒', tiles: [
              _Tile(icon: '⏰', label: '交租提醒设置', note: '提前 1/3/7 天 · 当天 · 逾期每日'),
            ]),
            _Group(title: '数据', tiles: [
              _Tile(icon: '📥', label: '导入历史账单', note: 'CSV 映射导入 / 手动补录'),
              _Tile(icon: '☁️', label: '备份与恢复', note: 'iCloud 自动 · JSON 手动导出'),
            ]),
            _Group(title: '其他', tiles: [
              _Tile(icon: '📄', label: '合同附件', note: '图片 / PDF 存档'),
              _Tile(icon: 'ℹ️', label: '关于 RentBook', note: 'v1.0.0 · MIT'),
            ]),
          ],
        ),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.tiles});

  final String title;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 6),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                    fontWeight: FontWeight.w600)),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            child: Column(children: tiles),
          ),
        ],
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, this.note});

  final String icon;
  final String label;
  final String? note;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Text(icon, style: const TextStyle(fontSize: 22)),
        title: Text(label, style: const TextStyle(fontSize: 15)),
        subtitle: note == null
            ? null
            : Text(note!, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFFC7C7CC)),
        onTap: () {},
      );
}
