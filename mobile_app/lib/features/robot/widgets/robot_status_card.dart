import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_dot.dart';
import '../models/robot_status.dart';
import 'battery_indicator.dart';
import 'mode_chip.dart';

class RobotStatusCard extends StatelessWidget {
  const RobotStatusCard({
    super.key,
    required this.robotName,
    required this.status,
    required this.effectiveOnline,
  });

  final String robotName;
  final RobotStatus status;
  final bool effectiveOnline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final coordsText = (status.lat != null && status.lon != null)
        ? '${status.lat!.toStringAsFixed(4)}, ${status.lon!.toStringAsFixed(4)}'
        : '--';
    final taskText =
        status.currentTask?.isNotEmpty == true ? status.currentTask! : l10n.commonNone;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusDot(online: effectiveOnline, size: 12),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(robotName, style: textTheme.titleMedium),
                ),
                ModeChip(mode: status.mode),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${effectiveOnline ? l10n.commonOnline : l10n.commonOffline}  •  ${Formatters.lastSeenLocalized(status.lastSeen, l10n)}',
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                color: colors.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            BatteryIndicator(percent: status.battery),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.assignment_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.robotTaskLabel(taskText),
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.robotCoordinatesLabel(coordsText),
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
