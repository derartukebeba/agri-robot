import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';

class ControlButtons extends StatelessWidget {
  const ControlButtons({
    super.key,
    required this.online,
    required this.isRunning,
    required this.isIdle,
    required this.activeAction,
    required this.onStart,
    required this.onStop,
  });

  final bool online;
  final bool isRunning;
  final bool isIdle;
  final String? activeAction;
  final VoidCallback onStart;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final busy = activeAction != null;
    final startLoading = activeAction == 'start';
    final stopLoading = activeAction == 'stop';

    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: (!online || busy || isRunning) ? null : onStart,
            icon: startLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onPrimary,
                    ),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(l10n.robotStartShort),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: (!online || busy || isIdle) ? null : onStop,
            icon: stopLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primary,
                    ),
                  )
                : const Icon(Icons.stop),
            label: Text(l10n.robotStopShort),
          ),
        ),
      ],
    );
  }
}
