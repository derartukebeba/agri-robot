import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../drive_controller.dart';

class ManualDrivePad extends StatelessWidget {
  const ManualDrivePad({
    super.key,
    required this.enabled,
    required this.speedPreset,
    required this.onSpeedChanged,
    required this.onDrive,
    required this.onRelease,
    this.latencyMs,
    this.warningMessage,
  });

  final bool enabled;
  final DriveSpeedPreset speedPreset;
  final ValueChanged<DriveSpeedPreset> onSpeedChanged;
  final void Function(double vx, double wz) onDrive;
  final VoidCallback onRelease;
  final int? latencyMs;
  final String? warningMessage;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final latencyColor = latencyMs == null
        ? cs.onSurfaceVariant
        : (latencyMs! > 500
            ? cs.error
            : (latencyMs! > 250 ? cs.warning : cs.success));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Manual drive', style: textTheme.titleMedium),
                ),
                Chip(
                  avatar: Icon(Icons.network_ping, size: 15, color: latencyColor),
                  label: Text(
                    latencyMs != null ? '${latencyMs}ms' : '-- ms',
                    style: TextStyle(color: latencyColor, fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Speed limit', style: textTheme.bodySmall),
            const SizedBox(height: 6),
            SegmentedButton<DriveSpeedPreset>(
              segments: [
                for (final p in DriveSpeedPreset.values)
                  ButtonSegment(
                    value: p,
                    label: Text('${p.label} ${p.maxSpeed.toStringAsFixed(1)}'),
                  ),
              ],
              selected: {speedPreset},
              onSelectionChanged: (sel) {
                if (sel.isNotEmpty) onSpeedChanged(sel.first);
              },
            ),
            if (warningMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cs.error.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: cs.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        warningMessage!,
                        style: textTheme.bodySmall?.copyWith(color: cs.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Center(
              child: _HoldDriveButton(
                icon: Icons.arrow_upward,
                label: 'Forward',
                enabled: enabled,
                onHoldStart: () => onDrive(1.0, 0.0),
                onHoldEnd: onRelease,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _HoldDriveButton(
                  icon: Icons.rotate_left,
                  label: 'Left',
                  enabled: enabled,
                  onHoldStart: () => onDrive(0.0, -1.0),
                  onHoldEnd: onRelease,
                ),
                const SizedBox(width: 10),
                FilledButton.tonalIcon(
                  onPressed: onRelease,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
                const SizedBox(width: 10),
                _HoldDriveButton(
                  icon: Icons.rotate_right,
                  label: 'Right',
                  enabled: enabled,
                  onHoldStart: () => onDrive(0.0, 1.0),
                  onHoldEnd: onRelease,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: _HoldDriveButton(
                icon: Icons.arrow_downward,
                label: 'Back',
                enabled: enabled,
                onHoldStart: () => onDrive(-1.0, 0.0),
                onHoldEnd: onRelease,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldDriveButton extends StatelessWidget {
  const _HoldDriveButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onHoldStart,
    required this.onHoldEnd,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Listener(
      onPointerDown: enabled ? (_) => onHoldStart() : null,
      onPointerUp: enabled ? (_) => onHoldEnd() : null,
      onPointerCancel: enabled ? (_) => onHoldEnd() : null,
      child: AbsorbPointer(
        absorbing: !enabled,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: enabled ? cs.secondary.withValues(alpha: 0.45) : cs.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled ? cs.primary : cs.onSurface.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: enabled ? cs.primary : cs.onSurface.withValues(alpha: 0.35),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: enabled ? cs.primary : cs.onSurface.withValues(alpha: 0.35),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
