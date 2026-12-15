import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/thresholds.dart';
import '../theme/app_colors.dart';

class SensorTile extends StatefulWidget {
  const SensorTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.unit = '',
    this.status = SensorStatus.normal,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final SensorStatus status;
  final VoidCallback? onTap;

  @override
  State<SensorTile> createState() => _SensorTileState();
}

class _SensorTileState extends State<SensorTile> {
  bool _flashing = false;
  Timer? _flashTimer;

  @override
  void didUpdateWidget(covariant SensorTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != '--') {
      _flashTimer?.cancel();
      setState(() => _flashing = true);
      _flashTimer = Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _flashing = false);
      });
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  Color _statusColor(ColorScheme colors) {
    if (widget.value == '--') return colors.onSurface.withValues(alpha: 0.45);
    switch (widget.status) {
      case SensorStatus.normal:
        return colors.success;
      case SensorStatus.warning:
        return colors.warning;
      case SensorStatus.critical:
        return colors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final statusColor = _statusColor(colors);
    final displayValue =
        (widget.value == '--' || widget.unit.isEmpty) ? widget.value : '${widget.value} ${widget.unit}';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _flashing
                ? colors.secondary.withValues(alpha: 0.7)
                : colors.secondary.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _flashing ? colors.primary : colors.outline.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(widget.icon, size: 18, color: statusColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.75),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.circle, size: 8, color: statusColor),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                displayValue,
                style: textTheme.titleMedium?.copyWith(color: statusColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
