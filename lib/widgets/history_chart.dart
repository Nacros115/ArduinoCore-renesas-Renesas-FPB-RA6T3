import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../ble/protocol.dart';
import '../models/metric.dart';

/// Line chart of one metric over a time window. Long histories are averaged into buckets.
class HistoryChart extends StatelessWidget {
  const HistoryChart({super.key, required this.history, required this.metric, required this.window, this.color});

  final List<Measurement> history;
  final Metric metric;
  final Duration window;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final from = now.subtract(window);
    final pts = <FlSpot>[];
    const maxPoints = 240;
    final bucketMs = math.max(1, window.inMilliseconds ~/ maxPoints);
    double sum = 0;
    int n = 0, bucket = -1;
    for (final m in history) {
      if (m.time.isBefore(from)) continue;
      final v = metric.valueOf(m);
      if (v == null) continue;
      final b = m.time.difference(from).inMilliseconds ~/ bucketMs;
      if (b != bucket && n > 0) {
        pts.add(FlSpot(bucket * bucketMs / 60000.0, sum / n));
        sum = 0;
        n = 0;
      }
      bucket = b;
      sum += v;
      n++;
    }
    if (n > 0) pts.add(FlSpot(bucket * bucketMs / 60000.0, sum / n));

    if (pts.length < 2) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text('Pas encore assez de mesures sur cette période',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
      );
    }
    var minY = pts.map((p) => p.y).reduce(math.min);
    var maxY = pts.map((p) => p.y).reduce(math.max);
    if (maxY - minY < 1e-6) {
      minY -= 1;
      maxY += 1;
    }
    final pad = (maxY - minY) * 0.15;
    final c = color ?? theme.colorScheme.primary;
    final totalMin = window.inMinutes.toDouble();
    final fmt = window.inHours >= 48 ? DateFormat('dd/MM') : DateFormat('HH:mm');

    return SizedBox(
      height: 220,
      child: Padding(
        padding: const EdgeInsets.only(right: 16, top: 12),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: totalMin,
            minY: minY - pad,
            maxY: maxY + pad,
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(color: theme.dividerColor.withAlpha(60), strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  getTitlesWidget: (v, meta) => Text(metric.format(v), style: theme.textTheme.labelSmall),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  interval: totalMin / 4,
                  getTitlesWidget: (v, meta) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(fmt.format(from.add(Duration(seconds: (v * 60).round()))), style: theme.textTheme.labelSmall),
                  ),
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) => spots
                    .map((s) => LineTooltipItem(
                          '${metric.format(s.y)} ${metric.unit}\n${fmt.format(from.add(Duration(seconds: (s.x * 60).round())))}',
                          TextStyle(color: c, fontWeight: FontWeight.w600),
                        ))
                    .toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: pts,
                isCurved: true,
                curveSmoothness: 0.2,
                preventCurveOverShooting: true,
                color: c,
                barWidth: 2.5,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [c.withAlpha(90), c.withAlpha(0)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
