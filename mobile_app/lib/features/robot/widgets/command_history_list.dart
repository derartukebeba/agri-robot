import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../models/robot_command.dart';
import 'command_status_chip.dart';

class CommandHistoryList extends StatelessWidget {
  const CommandHistoryList({
    super.key,
    required this.commands,
    this.timedOutCmdIds = const {},
  });

  final List<RobotCommand> commands;
  final Set<String> timedOutCmdIds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (commands.isEmpty) {
      return EmptyState(
        icon: Icons.history,
        title: l10n.robotNoCommands,
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: commands.length,
        separatorBuilder: (_, __) => Divider(
          height: 1,
          color: colors.outline.withValues(alpha: 0.5),
        ),
        itemBuilder: (context, index) {
          final cmd = commands[index];
          final effectiveStatus = timedOutCmdIds.contains(cmd.cmdId) &&
                  cmd.status == CommandStatus.sent
              ? CommandStatus.timeout
              : cmd.status;

          return ListTile(
            title: Text(
              l10n.commandActionLabel(cmd.action),
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              Formatters.commandTime(cmd.createdAt),
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                color: colors.onSurface.withValues(alpha: 0.7),
              ),
            ),
            trailing: CommandStatusChip(status: effectiveStatus),
          );
        },
      ),
    );
  }
}
