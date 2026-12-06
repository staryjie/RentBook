import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rentbook/core/money.dart';
import 'package:rentbook/core/palette.dart';
import 'package:rentbook/core/theme.dart';
import 'package:rentbook/data/stats_repository.dart';
import 'package:rentbook/domain/stats_engine.dart';
import 'package:rentbook/providers/providers.dart';

/// 统计仓库 Provider（M3）
final statsRepositoryProvider =
    Provider<StatsRepository>((ref) => StatsRepository(ref.watch(appDatabaseProvider)));

/// 近 12 个月账单 Future（统计页/柱状图）
final statsBillsProvider = FutureProvider.autoDispose<List<StatsBill>>(
    (ref) => ref.watch(statsRepositoryProvider).loadBills(months: 12));

/// 近 12 个月抄表事件 Future（折线图）
final statsMetersProvider = FutureProvider.autoDispose<List<StatsMeter>>(
    (ref) => ref.watch(statsRepositoryProvider).loadMeters(months: 12));

/// 统计页（原型 s-stats 还原）：统计卡 + 堆叠柱状图 + 水电折线
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync = ref.watch(statsBillsProvider);
    final metersAsync = ref.watch(statsMetersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('统计')),
      body: billsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败：$e')),
        data: (bills) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _SummaryCards(bills: bills),
            const SizedBox(height: 16),
            _BarCard(bills: bills),
            const SizedBox(height: 16),
            metersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('水电趋势加载失败：$e'),
              data: (meters) => _TrendCard(meters: meters),
            ),
          ],
        ),
      ),
    );
  }
}

/// 统计卡：已交合计 / 已交期数 / 待交期数 / 近12月月均
class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.bills});

  final List<StatsBill> bills;

  @override
  Widget build(BuildContext context) {
    final s = statsSummary(bills);
    final months = monthlyAggregate(bills, months: 12, today: DateTime.now());
    final avg = months.isEmpty
        ? 0
        : (months.fold<int>(0, (sum, m) => sum + m.totalCents) / months.length).round();

    return Row(
      children: [
        _card(context, '已交合计', formatCents(s.paidTotalCents), RentBookColors.green),
        const SizedBox(width: 10),
        _card(context, '已交期数', '${s.paidCount}', RentBookColors.primary),
        const SizedBox(width: 10),
        _card(context, '待交期数', '${s.unpaidCount}', RentBookColors.elec),
        const SizedBox(width: 10),
        _card(context, '月均支出', formatCents(avg), RentBookColors.fixed),
      ],
    );
  }

  Widget _card(BuildContext context, String label, String value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(value,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color),
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 11, color: appPalette(context, PaletteSlot.textSecondary))),
            ],
          ),
        ),
      );
}

/// 堆叠柱状图卡：房租/水费/电费/固定项
class _BarCard extends StatelessWidget {
  const _BarCard({required this.bills});

  final List<StatsBill> bills;

  @override
  Widget build(BuildContext context) {
    final data = monthlyAggregate(bills, months: 12, today: DateTime.now());
    return _SectionCard(
      title: '月度支出构成',
      child: data.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('暂无账单数据', style: TextStyle(color: Color(0xFF8E8E93)))),
            )
          : Column(
              children: [
                SizedBox(
                  height: 220,
                  child: BarChart(_barData(data)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _legend(RentBookColors.primary, '房租'),
                    _legend(RentBookColors.water, '水费'),
                    _legend(RentBookColors.elec, '电费'),
                    _legend(RentBookColors.fixed, '固定项'),
                  ],
                ),
              ],
            ),
    );
  }

  BarChartData _barData(List<MonthlyAgg> data) {
    // 金额统一换算为「元」展示（分 → 元）
    double yuan(int cents) => cents / 100;
    return BarChartData(
      maxY: _maxYuan(data),
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            getTitlesWidget: (v, _) => Text(
              v.toStringAsFixed(0),
              style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93)),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            getTitlesWidget: (v, _) {
              final i = v.toInt();
              if (i < 0 || i >= data.length) return const SizedBox.shrink();
              // 只显示首/尾/间隔≥2 的月份标签
              if (data.length > 6 && i % 2 != 0 && i != data.length - 1) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(data[i].label.substring(5), // MM
                    style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93))),
              );
            },
          ),
        ),
      ),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipItem: (group, gi, rod, ri) => _tooltip(group.x.toInt(), data),
        ),
      ),
      barGroups: [
        for (var i = 0; i < data.length; i++)
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: yuan(data[i].totalCents),
                width: 18,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                rodStackItems: [
                  BarChartRodStackItem(0, yuan(data[i].rentCents), RentBookColors.primary),
                  BarChartRodStackItem(
                      yuan(data[i].rentCents), yuan(data[i].rentCents + data[i].waterCents), RentBookColors.water),
                  BarChartRodStackItem(
                      yuan(data[i].rentCents + data[i].waterCents),
                      yuan(data[i].rentCents + data[i].waterCents + data[i].elecCents),
                      RentBookColors.elec),
                  BarChartRodStackItem(
                      yuan(data[i].rentCents + data[i].waterCents + data[i].elecCents),
                      yuan(data[i].totalCents),
                      RentBookColors.fixed),
                ],
              ),
            ],
          ),
      ],
    );
  }

  double _maxYuan(List<MonthlyAgg> data) {
    final max = data.fold<int>(0, (m, d) => d.totalCents > m ? d.totalCents : m);
    return max <= 0 ? 100 : (max / 100) * 1.15;
  }

  BarTooltipItem? _tooltip(int index, List<MonthlyAgg> data) {
    if (index < 0 || index >= data.length) return null;
    final d = data[index];
    return BarTooltipItem(
      '${d.label}  合计 ${formatCents(d.totalCents)}\n房租 ${formatCents(d.rentCents)} · 水 ${formatCents(d.waterCents)} · 电 ${formatCents(d.elecCents)}',
      const TextStyle(color: Colors.white, fontSize: 11),
    );
  }

  Widget _legend(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF666F7D))),
        ],
      );
}

/// 水电折线卡（金额 / 用量切换）
class _TrendCard extends StatefulWidget {
  const _TrendCard({required this.meters});

  final List<StatsMeter> meters;

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  bool _amountMode = true; // true=金额 false=用量

  @override
  Widget build(BuildContext context) {
    final points = utilityTrend(widget.meters);
    return _SectionCard(
      title: '水电趋势',
      trailing: _toggle(),
      child: points.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('暂无抄表数据', style: TextStyle(color: Color(0xFF8E8E93)))),
            )
          : Column(
              children: [
                SizedBox(height: 200, child: LineChart(_lineData(points))),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  children: [
                    _legend(RentBookColors.water, '水费'),
                    _legend(RentBookColors.elec, '电费'),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _toggle() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _seg('金额', _amountMode, () => setState(() => _amountMode = true)),
          _seg('用量', !_amountMode, () => setState(() => _amountMode = false)),
        ],
      );

  Widget _seg(String label, bool on, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: on ? RentBookColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 12, color: on ? Colors.white : appPalette(context, PaletteSlot.textTertiary))),
        ),
      );

  LineChartData _lineData(List<UtilityPoint> points) {
    double? val(UtilityPoint p, bool water) {
      final usage = water ? p.waterUsage : p.elecUsage;
      final cents = water ? p.waterCents : p.elecCents;
      if (usage == null) return null;
      return _amountMode ? (cents ?? 0) / 100 : usage;
    }

    final spotsW = <FlSpot>[];
    final spotsE = <FlSpot>[];
    for (var i = 0; i < points.length; i++) {
      final w = val(points[i], true);
      final e = val(points[i], false);
      if (w != null) spotsW.add(FlSpot(i.toDouble(), w));
      if (e != null) spotsE.add(FlSpot(i.toDouble(), e));
    }
    // 全部点位为空（如首月导入全无基线）时仍给一个 0 点：保证 minX/maxX
    // 覆盖整个窗口，X 轴标签（07 等）不因无 spot 而消失（真机回归 M8）
    if (spotsW.isEmpty && spotsE.isEmpty) {
      spotsW.add(const FlSpot(0, 0));
      if (points.length > 1) spotsW.add(FlSpot((points.length - 1).toDouble(), 0));
    }
    final all = [...spotsW.map((s) => s.y), ...spotsE.map((s) => s.y)];
    final maxV = all.isEmpty
        ? 100.0
        : all.reduce((a, b) => a > b ? a : b) * 1.2;

    LineChartBarData line(List<FlSpot> spots, Color c) => LineChartBarData(
          spots: spots,
          isCurved: true,
          barWidth: 2.5,
          color: c,
          dotData: const FlDotData(show: true),
        );

    return LineChartData(
      minY: 0,
      maxY: maxV,
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            getTitlesWidget: (v, _) => Text(
              _amountMode ? v.toStringAsFixed(0) : v.toStringAsFixed(0),
              style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93)),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            interval: 1, // 真机回归：不设 interval 时 fl_chart 在 x=0 两侧各画一次标签，月份重复
            getTitlesWidget: (v, _) {
              final i = v.toInt();
              if (i < 0 || i >= points.length) return const SizedBox.shrink();
              if ((v - i).abs() > 0.01) return const SizedBox.shrink();
              if (points.length > 6 && i % 2 != 0 && i != points.length - 1) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(points[i].label.substring(5),
                    style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93))),
              );
            },
          ),
        ),
      ),
      lineBarsData: [line(spotsW, RentBookColors.water), line(spotsE, RentBookColors.elec)],
    );
  }

  Widget _legend(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF666F7D))),
        ],
      );
}

/// 分组卡容器
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}
