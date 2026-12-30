import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/design_tokens.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/price_stats.dart';

const double _msPerDay = 24.0 * 60 * 60 * 1000;

/// P-02 price trend chart (PRD §6.5): five time ranges, ascending-by-date
/// line chart, one spot per record (same-day records are never overwritten),
/// touch tooltip with date + price, and explicit empty / single-point states.
class PriceChart extends StatelessWidget {
  const PriceChart({
    super.key,
    required this.series,
    required this.range,
    required this.onRangeChanged,
    required this.currency,
    required this.strings,
  });

  final List<PriceRecord> series;
  final PriceRange range;
  final ValueChanged<PriceRange> onRangeChanged;
  final String currency;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = filterByPriceRange(series, range);
    final digits = Money.fractionDigits(currency);
    var scale = 1;
    for (var i = 0; i < digits; i++) {
      scale *= 10;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.priceChartTitle,
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final option in PriceRange.values)
                  ChoiceChip(
                    label: Text(strings.rangeLabel(option)),
                    selected: option == range,
                    onSelected: (_) => onRangeChanged(option),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (points.isEmpty)
              _ChartPlaceholder(
                icon: Icons.show_chart_outlined,
                message: strings.chartNotEnoughData,
              )
            else if (points.length == 1)
              _ChartPlaceholder(
                icon: Icons.linear_scale_outlined,
                message: '${strings.chartSinglePoint} '
                    '${points.first.recordDate} · '
                    '${Money.formatMinor(points.first.priceMinor, currency)}',
              )
            else
              SizedBox(
                height: 220,
                child: LineChart(
                  _chartData(context, points, scale),
                  duration: Duration.zero,
                ),
              ),
          ],
        ),
      ),
    );
  }

  LineChartData _chartData(
    BuildContext context,
    List<PriceRecord> points,
    int scale,
  ) {
    final theme = Theme.of(context);
    final tokens = AppDesignTokens.of(context);
    final spots = <FlSpot>[
      for (final record in points)
        FlSpot(
          record.recordTime.millisecondsSinceEpoch / _msPerDay,
          record.priceMinor / scale,
        ),
    ];
    final minX = spots.first.x;
    final maxX = spots.last.x;
    final prices = points.map((r) => r.priceMinor / scale).toList();
    final minPrice = prices.reduce(math.min);
    final maxPrice = prices.reduce(math.max);
    final yPad = math.max(1.0, (maxPrice - minPrice) * 0.15);
    final minY = math.max(0.0, minPrice - yPad);
    final maxY = maxPrice + yPad;
    final yInterval = (maxY - minY) / 4;
    final xInterval = (maxX - minX) / 4;
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ) ??
        const TextStyle(fontSize: 10);

    return LineChartData(
      minX: minX,
      maxX: maxX,
      minY: minY,
      maxY: maxY,
      gridData: FlGridData(
        show: true,
        horizontalInterval: yInterval > 0 ? yInterval : null,
        verticalInterval: xInterval > 0 ? xInterval : null,
        getDrawingHorizontalLine: (_) => FlLine(
          color: theme.colorScheme.outlineVariant,
          strokeWidth: 0.6,
        ),
        getDrawingVerticalLine: (_) => FlLine(
          color: theme.colorScheme.outlineVariant,
          strokeWidth: 0.6,
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          left: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: xInterval > 0 ? xInterval : null,
            getTitlesWidget: (value, meta) => Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                DateFormat('MM/dd').format(
                  DateTime.fromMillisecondsSinceEpoch(
                    (value * _msPerDay).round(),
                    isUtc: true,
                  ).toLocal(),
                ),
                style: labelStyle,
              ),
            ),
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 54,
            interval: yInterval > 0 ? yInterval : null,
            getTitlesWidget: (value, meta) => Text(
              Money.formatMinor((value * scale).round(), currency),
              style: labelStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        handleBuiltInTouches: true,
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => theme.colorScheme.inverseSurface,
          getTooltipItems: (touchedSpots) => [
            for (final spot in touchedSpots)
              if (spot.spotIndex >= 0 && spot.spotIndex < points.length)
                LineTooltipItem(
                  '${points[spot.spotIndex].recordDate}\n'
                  '${Money.formatMinor(points[spot.spotIndex].priceMinor, currency)}',
                  TextStyle(
                    color: theme.colorScheme.onInverseSurface,
                    fontSize: 12,
                  ),
                ),
          ],
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: false,
          barWidth: 2,
          color: tokens.brand,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: tokens.brand.withValues(alpha: 0.08),
          ),
        ),
      ],
    );
  }
}

class _ChartPlaceholder extends StatelessWidget {
  const _ChartPlaceholder({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 120,
      width: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
