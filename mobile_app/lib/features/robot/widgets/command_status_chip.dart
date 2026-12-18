import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../models/robot_command.dart';

class CommandStatusChip extends StatelessWidget {
  const CommandStatusChip({
    super.key,
    required this.status,
  });

  final CommandStatus status;

  (Color background, Color foreground) _colors(ColorScheme colors) {
    switch (status) {
      case CommandStatus.sent:
      case CommandStatus.unknown:
        return (
          colors.onSurface.withValues(alpha: 0.1),
          colors.onSurface.withValues(alpha: 0.75),
        );
      case CommandStatus.accepted:
        return (colors.secondary, colors.onSecondary);
      case CommandStatus.done:
        return (colors.success.withValues(alpha: 0.15), colors.success);
      case CommandStatus.failed:
      case CommandStatus.timeout:
        return (colors.error.withValues(alpha: 0.15), colors.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
        l10n.commandStatusLabel(status),
        style: textTheme.bodyMedium?.copyWith(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
