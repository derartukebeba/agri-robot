import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/live/live_service.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/primary_button.dart';

class ConnectionIndicator extends ConsumerWidget {
  const ConnectionIndicator({super.key});

  (Color dotColor, String label) _appearance(
    BuildContext context,
    LiveConnectionState state,
    ColorScheme colors,
    bool isOffline,
  ) {
    final l10n = context.l10n;
    if (isOffline) {
      return (colors.onSurface.withValues(alpha: 0.38), l10n.commonOffline);
    }
    switch (state) {
      case LiveConnectionState.connected:
        return (colors.success, l10n.commonLive);
      case LiveConnectionState.connecting:
      case LiveConnectionState.reconnecting:
        return (colors.warning, l10n.commonReconnecting);
      case LiveConnectionState.offline:
        return (colors.onSurface.withValues(alpha: 0.38), l10n.commonOffline);
    }
  }

  void _showDetailsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final l10n = context.l10n;
          final service = ref.read(liveServiceProvider);
          final state =
              ref.watch(connectionStateProvider).valueOrNull ?? service.currentState;
          final isOffline = ref.watch(isOfflineProvider);
          final colors = Theme.of(context).colorScheme;
          final textTheme = Theme.of(context).textTheme;
          final (dotColor, label) = _appearance(context, state, colors, isOffline);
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
                    Text(
                      l10n.liveConnectionLabel(label),
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  lastMsg != null
                      ? l10n.liveLastMessage(Formatters.commandTime(lastMsg))
                      : l10n.liveLastMessageNone,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: l10n.liveReconnectNow,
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
    final isOffline = ref.watch(isOfflineProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final (dotColor, label) = _appearance(context, state, colors, isOffline);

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
