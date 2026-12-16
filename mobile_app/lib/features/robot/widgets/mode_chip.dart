import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/robot_status.dart';

class ModeChip extends StatelessWidget {
  const ModeChip({
    super.key,
    required this.mode,
  });

  final RobotMode mode;

  (Color background, Color foreground) _colors(ColorScheme colors) {
    switch (mode) {
      case RobotMode.idle:
        return (colors.secondary.withValues(alpha: 0.55), colors.onSecondary);
      case RobotMode.auto:
        return (colors.primary, colors.onPrimary);
      case RobotMode.manual:
        return (colors.warning.withValues(alpha: 0.2), colors.onSurface);
      case RobotMode.paused:
        return (colors.secondary.withValues(alpha: 0.75), colors.onSecondary);
      case RobotMode.returning:
        return (colors.success.withValues(alpha: 0.18), colors.success);
      case RobotMode.error:
        return (colors.error.withValues(alpha: 0.18), colors.error);
      case RobotMode.unknown:
        return (colors.onSurface.withValues(alpha: 0.1), colors.onSurface);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final (bg, fg) = _colors(colors);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        mode.label,
        style: textTheme.bodyMedium?.copyWith(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
