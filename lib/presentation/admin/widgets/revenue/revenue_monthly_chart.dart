import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_card.dart';
import 'revenue_metrics.dart';

enum _ChartView { bar, line, area }

const _subscriptionColor = AppUIConstants.success;
const _whatsAppColor = AppUIConstants.whatsapp;

/// Monthly revenue by source, switchable between bar, line and area views.
class RevenueMonthlyChart extends StatefulWidget {
  const RevenueMonthlyChart({super.key, required this.stats, this.months = 12});

  final RevenueStats stats;

  /// How many recent months to plot.
  final int months;

  @override
  State<RevenueMonthlyChart> createState() => _RevenueMonthlyChartState();
}

class _RevenueMonthlyChartState extends State<RevenueMonthlyChart> {
  _ChartView _view = _ChartView.bar;

  @override
  Widget build(BuildContext context) {
    final months = lastN(widget.stats.monthlyBySource, widget.months);
    if (months.length < 2) {
      return const RevenueCard(
        title: 'Monthly Revenue',
        child: Center(child: Text('Not enough data')),
      );
    }

    final maxY = months
        .map((m) => m.total)
        .fold<double>(0, (a, b) => b > a ? b : a);

    return RevenueCard(
      title: 'Monthly Revenue',
      subtitle: 'Last ${months.length} months, subscriptions + WhatsApp',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<_ChartView>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(
                value: _ChartView.bar,
                icon: Icon(Icons.bar_chart_rounded, size: 18),
                label: Text('Bar'),
              ),
              ButtonSegment(
                value: _ChartView.line,
                icon: Icon(Icons.show_chart_rounded, size: 18),
                label: Text('Line'),
              ),
              ButtonSegment(
                value: _ChartView.area,
                icon: Icon(Icons.area_chart_rounded, size: 18),
                label: Text('Area'),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _Legend(_subscriptionColor, 'Subscription'),
              _Legend(_whatsAppColor, 'WhatsApp'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: _view == _ChartView.bar
                ? _buildBar(months, maxY)
                : _buildLine(months, maxY, filled: _view == _ChartView.area),
          ),
        ],
      ),
    );
  }

  FlTitlesData _titles(List<MonthlyRevenueBySource> months) {
    return FlTitlesData(
      topTitles: const AxisTitles(),
      rightTitles: const AxisTitles(),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 46,
          getTitlesWidget: (v, meta) => v == meta.max
              ? const SizedBox()
              : Text(
                  '₹${formatCompact(v)}',
                  style: TextStyle(
                    fontSize: 9,
                    color: AppUIConstants.textSecondary,
                  ),
                ),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          interval: 1,
          getTitlesWidget: (v, _) {
            final i = v.toInt();
            if (i < 0 || i >= months.length) return const SizedBox();
            final isCurrent = i == months.length - 1;
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                DateFormat('MMM').format(months[i].date),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.normal,
                  color: isCurrent
                      ? _subscriptionColor
                      : AppUIConstants.textSecondary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  FlGridData _grid(double maxY) => FlGridData(
    drawVerticalLine: false,
    horizontalInterval: maxY > 0 ? maxY / 4 : 1,
    getDrawingHorizontalLine: (_) =>
        FlLine(color: AppUIConstants.border, strokeWidth: 1),
  );

  Widget _buildBar(List<MonthlyRevenueBySource> months, double maxY) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY > 0 ? maxY * 1.15 : 100,
        gridData: _grid(maxY),
        titlesData: _titles(months),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < months.length; i++)
            _barGroup(i, months[i], isCurrent: i == months.length - 1),
        ],
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItem: (group, _, _, _) => _tooltip(months[group.x]),
          ),
        ),
      ),
    );
  }

  BarChartGroupData _barGroup(
    int x,
    MonthlyRevenueBySource m, {
    required bool isCurrent,
  }) {
    final parts = [
      (m.subscription, _subscriptionColor),
      (m.whatsApp, _whatsAppColor),
    ];
    var start = 0.0;
    final stack = <BarChartRodStackItem>[];
    for (final (value, color) in parts) {
      if (value <= 0) continue;
      stack.add(
        BarChartRodStackItem(
          start,
          start + value,
          isCurrent ? color : color.withValues(alpha: 0.55),
        ),
      );
      start += value;
    }
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: start,
          width: 18,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          rodStackItems: stack,
        ),
      ],
    );
  }

  Widget _buildLine(
    List<MonthlyRevenueBySource> months,
    double maxY, {
    required bool filled,
  }) {
    List<FlSpot> spots(double Function(MonthlyRevenueBySource) pick) => [
      for (var i = 0; i < months.length; i++)
        FlSpot(i.toDouble(), pick(months[i])),
    ];

    LineChartBarData line(
      List<FlSpot> points,
      Color color, {
      double width = 2,
      bool fill = false,
    }) {
      return LineChartBarData(
        spots: points,
        isCurved: true,
        preventCurveOverShooting: true,
        color: color,
        barWidth: width,
        dotData: FlDotData(show: width > 2),
        belowBarData: BarAreaData(
          show: fill,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)],
          ),
        ),
      );
    }

    // Area view fills the total; line view also shows each add-on source.
    final bars = [
      line(
        spots((m) => m.total),
        AppUIConstants.primary,
        width: 3,
        fill: filled,
      ),
      line(spots((m) => m.subscription), _subscriptionColor),
      if (months.any((m) => m.whatsApp > 0))
        line(spots((m) => m.whatsApp), _whatsAppColor),
    ];

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY > 0 ? maxY * 1.15 : 100,
        gridData: _grid(maxY),
        titlesData: _titles(months),
        borderData: FlBorderData(show: false),
        lineBarsData: filled ? [bars.first] : bars,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touched) {
              if (touched.isEmpty) return [];
              // One tooltip for the month, attached to the first touched spot.
              final month = months[touched.first.x.toInt()];
              final tip = _tooltip(month);
              return [
                LineTooltipItem(
                  tip.text,
                  tip.textStyle,
                  children: tip.children,
                ),
                for (var i = 1; i < touched.length; i++) null,
              ];
            },
          ),
        ),
      ),
    );
  }

  static String _money(double v) =>
      '₹${NumberFormat('#,##,###', 'en_IN').format(v.round())}';

  static BarTooltipItem _tooltip(MonthlyRevenueBySource m) {
    final total = m.total;
    final rows = [
      ('Subscription', m.subscription),
      ('WhatsApp', m.whatsApp),
    ].where((r) => r.$2 > 0);

    return BarTooltipItem(
      '${DateFormat('MMM yy').format(m.date)}  ${_money(total)}\n',
      const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      children: [
        for (final r in rows)
          TextSpan(
            text: '${r.$1}  ${_money(r.$2)}\n',
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: AppUIConstants.textSecondary),
        ),
      ],
    );
  }
}
