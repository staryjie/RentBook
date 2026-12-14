import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rentbook/core/money.dart';
import 'package:rentbook/core/palette.dart';
import 'package:rentbook/core/theme.dart';
import 'package:rentbook/data/stats_repository.dart';
import 'package:rentbook/domain/contract.dart' show ContractStatus;
import 'package:rentbook/domain/stats_engine.dart';
import 'package:rentbook/providers/providers.dart';

/// 统计仓库 Provider（M3）
final statsRepositoryProvider =
    Provider<StatsRepository>((ref) => StatsRepository(ref.watch(appDatabaseProvider)));

/// 统计口径（F-35）：当前进行中合同 / 全部历史合同
enum StatsScope { current, all }

/// 统计时间窗（F-30）：12 / 24 / 0=全部
final statsScopeProvider = StateProvider<StatsScope>((ref) => StatsScope.current);
final statsWindowProvider = StateProvider<int>((ref) => 12);

/// 当前进行中合同 id（口径=当前合同时用它过滤；无合同返回 null）
final statsActiveContractIdProvider = Provider<int?>((ref) {
  final contracts = ref.watch(contractsProvider).value ?? [];
  for (final c in contracts) {
    if (c.status == ContractStatus.active) return c.id;
  }
  return null;
});

/// 当前口径 + 时间窗下的账单（F-30/F-35）
final statsBillsProvider = FutureProvider.autoDispose<List<StatsBill>>((ref) {
  final scope = ref.watch(statsScopeProvider);
  final window = ref.watch(statsWindowProvider);
  final contractId =
      scope == StatsScope.current ? ref.watch(statsActiveContractIdProvider) : null;
  return ref.watch(statsRepositoryProvider).loadBills(months: window, contractId: contractId);
});

/// 当前口径 + 时间窗下的抄表事件（F-30/F-35）
final statsMetersProvider = FutureProvider.autoDispose<List<StatsMeter>>((ref) {
  final scope = ref.watch(statsScopeProvider);
  final window = ref.watch(statsWindowProvider);
  final contractId =
      scope == StatsScope.current ? ref.watch(statsActiveContractIdProvider) : null;
  return ref.watch(statsRepositoryProvider).loadMeters(months: window, contractId: contractId);
});

/// 点柱命中的月份标签（越界返回 null），便于单测 touchCallback 的索引→月份映射。
String? monthLabelAt(int index, List<MonthlyAgg> data) =>
    (index >= 0 && index < data.length) ? data[index].label : null;

/// 统计页（原型 s-stats 还原）：统计卡 + 堆叠柱状图 + 水电折线
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync = ref.watch(statsBillsProvider);
    final metersAsync = ref.watch(statsMetersProvider);
    final scope = ref.watch(statsScopeProvider);
    final window = ref.watch(statsWindowProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('统计'),
        // 原型 nav 右侧「当前合同」：口径切换（F-35）
        actions: [
          TextButton(
            onPressed: () => ref.read(statsScopeProvider.notifier).state =
                scope == StatsScope.current ? StatsScope.all : StatsScope.current,
            child: Text(
              scope == StatsScope.current ? '当前合同 ▾' : '全部历史 ▾',
              style: const TextStyle(
                  fontSize: 14,
                  color: RentBookColors.primary,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
      body: billsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败：$e')),
        data: (bills) => ListView(
          // 底部留白加大到 40：滚到末尾时最后一张图卡不贴底部导航栏（真机回归 F-30）
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            // F-30 时间窗切换：12 / 24 / 全部
            Row(
              children: [
                Text('时间窗',
                    style: TextStyle(
                        fontSize: 12,
                        color: appPalette(context, PaletteSlot.textSecondary))),
                const SizedBox(width: 8),
                _windowSeg(context, ref, window, 12, '近12期'),
                _windowSeg(context, ref, window, 24, '近24期'),
                _windowSeg(context, ref, window, 0, '全部'),
              ],
            ),
            const SizedBox(height: 12),
            _SummaryCards(bills: bills),
            const SizedBox(height: 16),
            _BarCard(bills: bills, window: window),
            const SizedBox(height: 16),
            metersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('水电趋势加载失败：$e'),
              data: (meters) => _TrendCard(meters: meters, window: window),
            ),
            const SizedBox(height: 16),
            // 原型第三张图卡：费用构成 donut + 口径分段控件（F-32）
            _DonutCard(bills: bills),
          ],
        ),
      ),
    );
  }

  Widget _windowSeg(BuildContext context, WidgetRef ref, int current, int value, String label) {
    final on = current == value;
    return GestureDetector(
      onTap: () => ref.read(statsWindowProvider.notifier).state = value,
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: on ? RentBookColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                color: on
                    ? Colors.white
                    : appPalette(context, PaletteSlot.textTertiary))),
      ),
    );
  }
}

/// 统计卡（原型 2×2：月均总支出 / 近 6 期合计 / 水电占比 / 已交 · 待交）
class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.bills});

  final List<StatsBill> bills;

  @override
  Widget build(BuildContext context) {
    final s = statsSummary(bills);
    final months = monthlyAggregate(bills, months: 6, today: DateTime.now());
    final total = months.fold<int>(0, (sum, m) => sum + m.totalCents);
    final utility = months.fold<int>(0, (sum, m) => sum + m.waterCents + m.elecCents);
    final avg = months.isEmpty ? 0 : (total / months.length).round();
    final ratio = total == 0 ? '0%' : '${(utility / total * 100).toStringAsFixed(1)}%';

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.2,
      children: [
        _card(context, '月均总支出', formatCents(avg), RentBookColors.primary),
        _card(context, '近 6 期合计', formatCents(total), RentBookColors.green),
        _card(context, '水电占比', ratio, RentBookColors.elec),
        _card(context, '已交 / 待交', '${s.paidCount} / ${s.unpaidCount}',
            RentBookColors.fixed),
      ],
    );
  }

  Widget _card(BuildContext context, String label, String value, Color color) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: appPalette(context, PaletteSlot.card),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: appPalette(context, PaletteSlot.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: appPalette(context, PaletteSlot.textSecondary))),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, color: color),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}

/// 堆叠柱状图卡：房租/水费/电费/固定项（F-30 时间窗跟随全局）
class _BarCard extends StatelessWidget {
  const _BarCard({required this.bills, required this.window});

  final List<StatsBill> bills;
  final int window; // 12 / 24 / 0=全部

  @override
  Widget build(BuildContext context) {
    final data = monthlyAggregate(bills,
        months: window == 0 ? 120 : window, today: DateTime.now());
    final windowLabel =
        window == 0 ? '全部' : '近 $window 期';
    return _SectionCard(
      title: '月度支出构成',
      trailing: Text(windowLabel,
          style: TextStyle(
              fontSize: 12,
              color: appPalette(context, PaletteSlot.textTertiary))),
      child: data.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('暂无账单数据', style: TextStyle(color: Color(0xFF8E8E93)))),
            )
          : Column(
              children: [
                SizedBox(
                  height: 220,
                  child: BarChart(_barData(data, context)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _legend(RentBookColors.primary, '房租'),
                    _legend(RentBookColors.water, '水费'),
                    _legend(RentBookColors.elec, '电费'),
                    _legend(RentBookColors.fixed, '固定项'),
                    Text('点击柱子查看当月 →',
                        style: TextStyle(
                            fontSize: 11,
                            color: appPalette(
                                context, PaletteSlot.textTertiary))),
                  ],
                ),
              ],
            ),
    );
  }

  BarChartData _barData(List<MonthlyAgg> data, BuildContext context) {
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
        // F-30 点柱进明细：点击柱子弹出该月账单列表供选择
        touchCallback: (event, response) {
          if (event is FlTapUpEvent &&
              response != null &&
              response.spot != null) {
            final label = monthLabelAt(response.spot!.touchedBarGroupIndex, data);
            if (label != null) _showMonthBills(context, label);
          }
        },
      ),
      barGroups: [
        for (var i = 0; i < data.length; i++)
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                // 审计 #5：totalCents 含 adjustCents（减免-/补收+），分项之和可能与之不等。
                // 按 total/分项和 等比缩放各段，保证栈段之和恒等于 toY（永不反转/超出），
                // 真实金额与调整额见 tooltip；adjust=0 时 scale=1，视觉完全不变。
                toY: yuan(data[i].totalCents),
                width: 18,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                rodStackItems: _stackItems(data[i], yuan),
              ),
            ],
          ),
      ],
    );
  }

  /// 柱状图栈段（审计 #5）： rent / 水 / 电 / 固定+调整，等比缩放至 totalCents。
  List<BarChartRodStackItem> _stackItems(MonthlyAgg d, double Function(int) yuan) {
    final sum = d.rentCents + d.waterCents + d.elecCents + d.fixedCents;
    final scale = sum > 0 ? d.totalCents / sum : 1.0;
    final r = yuan(d.rentCents) * scale;
    final w = yuan(d.waterCents) * scale;
    final e = yuan(d.elecCents) * scale;
    final top = yuan(d.totalCents);
    return [
      BarChartRodStackItem(0, r, RentBookColors.primary),
      BarChartRodStackItem(r, r + w, RentBookColors.water),
      BarChartRodStackItem(r + w, r + w + e, RentBookColors.elec),
      BarChartRodStackItem(r + w + e, top, RentBookColors.fixed),
    ];
  }

  double _maxYuan(List<MonthlyAgg> data) {
    final max = data.fold<int>(0, (m, d) => d.totalCents > m ? d.totalCents : m);
    return max <= 0 ? 100 : (max / 100) * 1.15;
  }

  /// 点柱后弹出该月账单列表（一个月可能有多张），点击某条进详情
  void _showMonthBills(BuildContext context, String label) {
    final monthBills = billsOfMonth(bills, label);
    if (monthBills.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MonthBillsSheet(
        label: label,
        bills: monthBills,
        onPick: (bill) {
          Navigator.of(context).pop();
          context.push('/bills/${bill.id}');
        },
      ),
    );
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

/// 点柱后弹出的当月账单选择列表（独立 widget 便于 widget 测试）。
/// [onPick] 回传被点击账单，由调用方负责弹窗 pop + 路由跳转。
class MonthBillsSheet extends StatelessWidget {
  const MonthBillsSheet({
    super.key,
    required this.label,
    required this.bills,
    required this.onPick,
  });

  final String label;
  final List<StatsBill> bills;
  final ValueChanged<StatsBill> onPick;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: appPalette(context, PaletteSlot.card),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label 账单（${bills.length} 张）',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: appPalette(context, PaletteSlot.textPrimary))),
            const SizedBox(height: 12),
            ...bills.map((b) => ListTile(
                  key: ValueKey('bill-${b.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: b.paid
                        ? RentBookColors.primary.withOpacity(0.15)
                        : const Color(0xFFFF9500).withOpacity(0.15),
                    child: Icon(
                      b.paid ? Icons.check_circle : Icons.schedule,
                      color: b.paid ? RentBookColors.primary : const Color(0xFFFF9500),
                      size: 20,
                    ),
                  ),
                  title: Text(
                      '交租日 ${b.dueDate.month}月${b.dueDate.day}日 · ${formatCents(b.totalCents)}',
                      style: const TextStyle(fontSize: 14)),
                  subtitle: Text(b.paid ? '已交' : '待交',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => onPick(b),
                )),
          ],
        ),
      );
}

/// 水电折线卡（金额 / 用量切换；F-31 超 24 期自动季度聚合；F-34 异常月标记）
class _TrendCard extends StatefulWidget {
  const _TrendCard({required this.meters, required this.window});

  final List<StatsMeter> meters;
  final int window; // 12 / 24 / 0=全部

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  bool _amountMode = true; // true=金额 false=用量

  @override
  Widget build(BuildContext context) {
    // F-31：时间窗内点数 > 24 时按季度聚合，避免 24+ 个点挤成一片
    final monthly = utilityTrend(widget.meters);
    final points = monthly.length > 24 ? quarterlyTrend(monthly) : monthly;
    final aggregated = monthly.length > 24;
    // F-34：异常月（本期用量 > 近 3 期均值 ×1.5），按 label 标记到 X 轴
    final anomalies = detectAnomalies(widget.meters);
    final anomalyLabels = anomalies.map((a) => a.label).toSet();
    final quarterAnomalyLabels = <String>{};
    if (aggregated) {
      for (final a in anomalies) {
        final parts = a.label.split('-');
        final q = (int.parse(parts[1]) - 1) ~/ 3 + 1;
        quarterAnomalyLabels.add('${parts[0]}-Q$q');
      }
    }
    final markedLabels = aggregated ? quarterAnomalyLabels : anomalyLabels;
    return _SectionCard(
      title: '水电趋势${aggregated ? ' · 按季度' : ''}',
      trailing: _toggle(),
      child: points.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('暂无抄表数据', style: TextStyle(color: Color(0xFF8E8E93)))),
            )
          : Column(
              children: [
                SizedBox(height: 200, child: LineChart(_lineData(points, markedLabels))),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  children: [
                    _legend(RentBookColors.water, '水费'),
                    _legend(RentBookColors.elec, '电费'),
                    if (anomalies.isNotEmpty)
                      Text('❗ 异常月 ×${anomalies.length}',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFFF9500))),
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

  LineChartData _lineData(List<UtilityPoint> points, Set<String> anomalyLabels) {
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
              final label = points[i].label;
              final marked = anomalyLabels.contains(label);
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${marked ? '❗' : ''}${aggregatedLabel(label)}',
                  style: TextStyle(
                      fontSize: 10,
                      color: marked ? const Color(0xFFFF9500) : const Color(0xFF8E8E93)),
                ),
              );
            },
          ),
        ),
      ),
      lineBarsData: [line(spotsW, RentBookColors.water), line(spotsE, RentBookColors.elec)],
    );
  }

  /// 季度标签显示 Qn，月度标签显示 MM
  String aggregatedLabel(String label) =>
      label.contains('-Q') ? label.substring(label.indexOf('-Q') + 1) : label.substring(5);

  Widget _legend(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF666F7D))),
        ],
      );
}

/// 费用构成 donut 卡（原型：近12期/近6期/全部 分段 + 中空环 + 中心月均 + 图例百分比）
class _DonutCard extends StatefulWidget {
  const _DonutCard({required this.bills});

  final List<StatsBill> bills;

  @override
  State<_DonutCard> createState() => _DonutCardState();
}

class _DonutCardState extends State<_DonutCard> {
  int _window = 6; // 6 / 12 / 0=全部

  @override
  Widget build(BuildContext context) {
    final months = monthlyAggregate(widget.bills,
        months: _window == 0 ? 120 : _window, today: DateTime.now());
    final rent = months.fold<int>(0, (s, m) => s + m.rentCents);
    final water = months.fold<int>(0, (s, m) => s + m.waterCents);
    final elec = months.fold<int>(0, (s, m) => s + m.elecCents);
    final fixed = months.fold<int>(0, (s, m) => s + m.fixedCents);
    // 审计 #5：分母用真实 totalCents 之和（含 adjustCents），月均随之用全额；
    // 四项可见分段按 total/分项和 等比缩放，保证占比之和恒为 100%（adjust<0 时也不反转）。
    final total = months.fold<int>(0, (s, m) => s + m.totalCents);
    final partsSum = rent + water + elec + fixed;
    final scale = partsSum > 0 ? total / partsSum : 1.0;
    final r = (rent * scale).round();
    final w = (water * scale).round();
    final e = (elec * scale).round();
    final f = total - r - w - e; // 固定+调整，兜底保证四项之和 == total
    final avg = months.isEmpty ? 0 : (total / months.length).round();
    String pct(int v) => total == 0 ? '0%' : '${(v / total * 100).toStringAsFixed(1)}%';

    return _SectionCard(
      title: '费用构成',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _seg('近12期', 12),
          _seg('近6期', 6),
          _seg('全部', 0),
        ],
      ),
      child: total == 0
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('暂无账单数据', style: TextStyle(color: Color(0xFF8E8E93)))),
            )
          : Column(
              children: [
                SizedBox(
                  height: 168,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 54,
                          sections: [
                            _section(r, RentBookColors.primary),
                            _section(w, RentBookColors.water),
                            _section(e, RentBookColors.elec),
                            _section(f, RentBookColors.fixed),
                          ],
                        ),
                        duration: const Duration(milliseconds: 250),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(formatCents(avg),
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: RentBookColors.primary)),
                          Text('月均',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: appPalette(
                                      context, PaletteSlot.textSecondary))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _legend(RentBookColors.primary, '房租 ${pct(r)}'),
                    _legend(RentBookColors.water, '水 ${pct(w)}'),
                    _legend(RentBookColors.elec, '电 ${pct(e)}'),
                    _legend(RentBookColors.fixed, '固定/调整 ${pct(f)}'),
                  ],
                ),
              ],
            ),
    );
  }

  PieChartSectionData _section(int cents, Color color) => PieChartSectionData(
        value: cents.toDouble(),
        color: color,
        title: '',
        radius: 34,
        showTitle: false,
      );

  Widget _seg(String label, int window) => GestureDetector(
        onTap: () => setState(() => _window = window),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: _window == window
                ? RentBookColors.primary
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: _window == window
                      ? Colors.white
                      : appPalette(context, PaletteSlot.textTertiary))),
        ),
      );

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
        // 卡片底部多留 4px：图例/坐标标签不贴卡片底边（真机回归 F-30）
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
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
