import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/live/live_service.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/primary_button.dart';

class ConnectionIndicator extends ConsumerWidget {
  const ConnectionIndicator({super.key});

  (Color dotColor, String label) _appearance(
    LiveConnectionState state,
    ColorScheme colors,
  ) {
    switch (state) {
      case LiveConnectionState.connected:
        return (colors.success, 'Live');
      case LiveConnectionState.connecting:
      case LiveConnectionState.reconnecting:
        return (colors.warning, 'Reconnecting...');
      case LiveConnectionState.offline:
        return (colors.onSurface.withValues(alpha: 0.38), 'Offline');
    }
  }

  void _showDetailsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final service = ref.read(liveServiceProvider);
          final state = ref.watch(connectionStateProvider).valueOrNull ?? service.currentState;
          final colors = Theme.of(context).colorScheme;
          final textTheme = Theme.of(context).textTheme;
          final (dotColor, label) = _appearance(state, colors);
          final lastMsg = service.lastMessageAt;

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.circle, size: 12, color: dotColor),
                    const SizedBox(width: 10),
                    Text('Live connection: $label', style: textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  lastMsg != null
                      ? 'Last message: ${Formatters.commandTime(lastMsg)}'
                      : 'Last message: None yet',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Reconnect now',
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    service.reconnectNow();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectionStateProvider).valueOrNull ??
        ref.read(liveServiceProvider).currentState;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final (dotColor, label) = _appearance(state, colors);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _showDetailsSheet(context, ref),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 8, color: dotColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
