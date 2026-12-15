import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';

class MoistureChart extends ConsumerWidget {
  final String deviceId;
  const MoistureChart({super.key, required this.deviceId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(seriesProvider((deviceId, 'moisture', '24h')));
    return SizedBox(
      height: 140,
      child: s.when(
        data: (pts) => LineChart(LineChartData(
          titlesData: const FlTitlesData(show: false),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: Theme.of(context).colorScheme.primary,
              dotData: const FlDotData(show: false),
              spots: [for (var i = 0; i < pts.length; i++) FlSpot(i.toDouble(), pts[i].value)],
            ),
          ],
        )),
        loading: () => const SizedBox(),
        error: (_, __) => const SizedBox(),
      ),
    );
  }
}
