import 'package:flutter/material.dart';

// TODO: Set kEnableManualDrive = true once robot firmware supports hold-to-move commands.
const bool kEnableManualDrive = false;

class ManualDrivePad extends StatelessWidget {
  const ManualDrivePad({
    super.key,
    required this.enabled,
    required this.onMoveStart,
    required this.onMoveStop,
  });

  final bool enabled;
  final ValueChanged<String> onMoveStart;
  final VoidCallback onMoveStop;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Manual drive', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            _HoldDirectionButton(
              icon: Icons.arrow_upward,
              label: 'Forward',
              enabled: enabled,
              onPressed: () => onMoveStart('forward'),
              onReleased: onMoveStop,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _HoldDirectionButton(
                  icon: Icons.arrow_back,
                  label: 'Left',
                  enabled: enabled,
                  onPressed: () => onMoveStart('left'),
                  onReleased: onMoveStop,
                ),
                const SizedBox(width: 12),
                FilledButton.tonalIcon(
                  onPressed: enabled ? onMoveStop : null,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
                const SizedBox(width: 12),
                _HoldDirectionButton(
                  icon: Icons.arrow_forward,
                  label: 'Right',
                  enabled: enabled,
                  onPressed: () => onMoveStart('right'),
                  onReleased: onMoveStop,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _HoldDirectionButton(
              icon: Icons.arrow_downward,
              label: 'Back',
              enabled: enabled,
              onPressed: () => onMoveStart('back'),
              onReleased: onMoveStop,
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldDirectionButton extends StatelessWidget {
  const _HoldDirectionButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
    required this.onReleased,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;
  final VoidCallback onReleased;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: enabled ? (_) => onPressed() : null,
      onTapUp: enabled ? (_) => onReleased() : null,
      onTapCancel: enabled ? onReleased : null,
      child: OutlinedButton.icon(
        onPressed: enabled ? () {} : null,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
