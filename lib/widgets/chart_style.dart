import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Axis labels of every chart.
TextStyle axisStyle(BuildContext context) =>
    TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);

/// A daily line whose last step, ending in the unfinished today, is dashed.
List<LineChartBarData> todayDashed(List<FlSpot> spots, Color color) {
  LineChartBarData line(List<FlSpot> part, {List<int>? dash}) => LineChartBarData(
        spots: part,
        isCurved: true,
        curveSmoothness: 0.15,
        preventCurveOverShooting: true,
        color: color,
        barWidth: 2.5,
        dashArray: dash,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.1)),
      );
  if (spots.length < 2) return [line(spots)];
  return [
    line(spots.sublist(0, spots.length - 1)),
    line(spots.sublist(spots.length - 2), dash: const [5, 4]),
  ];
}

/// Both parts hold the day before today; its tooltip is shown only once.
bool isJoint(LineBarSpot spot, int days) => spot.barIndex == 1 && spot.x.toInt() == days - 2;
