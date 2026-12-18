import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/providers.dart';
import '../../../core/utils/formatters.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final liveTime = ref.watch(deviceLastUpdatedProvider(widget.deviceId));
    final effectiveTime = liveTime ?? widget.fallbackTime;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Text(
      Formatters.updatedAgoLocalized(effectiveTime, l10n),
      style: textTheme.bodyMedium?.copyWith(
        fontSize: 12,
        color: colors.onSurface.withValues(alpha: 0.65),
      ),
    );
  }
}
