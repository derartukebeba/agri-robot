import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers.dart';

class LiveUpdatedText extends ConsumerStatefulWidget {
  const LiveUpdatedText({
    super.key,
    required this.deviceId,
    this.fallbackTime,
  });

  final String deviceId;
  final DateTime? fallbackTime;

  @override
  ConsumerState<LiveUpdatedText> createState() => _LiveUpdatedTextState();
}

class _LiveUpdatedTextState extends ConsumerState<LiveUpdatedText> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatUpdated(DateTime? time) {
    if (time == null) return 'Not updated yet';
    final diff = DateTime.now().difference(time.toLocal());
    if (diff.inSeconds < 1) return 'Updated just now';
    if (diff.inSeconds < 60) return 'Updated ${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
    return 'Updated ${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final liveTime = ref.watch(deviceLastUpdatedProvider(widget.deviceId));
    final effectiveTime = liveTime ?? widget.fallbackTime;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Text(
      _formatUpdated(effectiveTime),
      style: textTheme.bodyMedium?.copyWith(
        fontSize: 12,
        color: colors.onSurface.withValues(alpha: 0.65),
      ),
    );
  }
}
