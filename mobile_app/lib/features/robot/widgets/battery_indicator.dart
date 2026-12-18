import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';

class BatteryIndicator extends StatelessWidget {
  const BatteryIndicator({
    super.key,
    required this.percent,
  });

  final double percent;

  Color _batteryColor(ColorScheme colors) {
    if (percent < 20) return colors.error;
    if (percent < 40) return colors.warning;
    return colors.success;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final barColor = _batteryColor(colors);
    final normalized = (percent / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.battery_std, size: 18, color: barColor),
            const SizedBox(width: 6),
            Text(l10n.sensorBattery, style: textTheme.bodyMedium),
            const Spacer(),
            Text(
              '${percent.toStringAsFixed(0)}%',
              style: textTheme.titleMedium?.copyWith(color: barColor),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: normalized,
            minHeight: 8,
            color: barColor,
            backgroundColor: colors.secondary.withValues(alpha: 0.4),
          ),
        ),
      ],
    );
  }
}
