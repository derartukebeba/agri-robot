import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class StatusDot extends StatelessWidget {
  const StatusDot({
    super.key,
    required this.online,
    this.size = 10,
  });

  final bool online;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Icon(
      Icons.circle,
      size: size,
      color: online ? colors.success : colors.onSurface.withValues(alpha: 0.38),
    );
  }
}
