import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';

class EmergencyStopButton extends StatefulWidget {
  const EmergencyStopButton({
    super.key,
    required this.enabled,
    required this.sending,
    required this.onTriggered,
  });

  final bool enabled;
  final bool sending;
  final VoidCallback onTriggered;

  @override
  State<EmergencyStopButton> createState() => _EmergencyStopButtonState();
}

class _EmergencyStopButtonState extends State<EmergencyStopButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdController;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _holdController.reset();
          if (widget.enabled && !widget.sending) {
            widget.onTriggered();
          }
        }
      });
  }

  @override
  void dispose() {
    _holdController.dispose();
    super.dispose();
  }

  void _startHold() {
    if (!widget.enabled || widget.sending) return;
    _holdController.forward(from: 0);
  }

  void _cancelHold() {
    if (_holdController.isAnimating) {
      _holdController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final active = widget.enabled && !widget.sending;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: active ? (_) => _startHold() : null,
      onPointerUp: (_) => _cancelHold(),
      onPointerCancel: (_) => _cancelHold(),
      child: AnimatedBuilder(
        animation: _holdController,
        builder: (context, _) {
          final holding = _holdController.isAnimating || _holdController.value > 0;
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: widget.enabled
                  ? colors.error
                  : colors.error.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: widget.sending
                      ? CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: colors.onError,
                        )
                      : Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: holding ? _holdController.value : 0,
                              strokeWidth: 3,
                              color: colors.onError,
                              backgroundColor: colors.onError.withValues(alpha: 0.25),
                            ),
                            Icon(
                              Icons.emergency_outlined,
                              size: 16,
                              color: colors.onError,
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    widget.sending
                        ? l10n.robotEmergencySending
                        : l10n.robotEmergencyHold,
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.onError,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
