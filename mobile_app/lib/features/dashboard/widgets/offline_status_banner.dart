import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';

class OfflineStatusBanner extends StatelessWidget {
  const OfflineStatusBanner({
    super.key,
    this.lastUpdated,
    this.onRetry,
  });

  final DateTime? lastUpdated;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.warning.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cloud_off_rounded, color: colors.onSurface),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.offlineBannerMessage,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                if (lastUpdated != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.offlineLastUpdatedLabel(
                      Formatters.commandTime(lastUpdated!),
                    ),
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 12,
                      color: colors.onSurface.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(l10n.commonRetry),
            ),
        ],
      ),
    );
  }
}

class CachedDataBadge extends StatelessWidget {
  const CachedDataBadge({super.key, required this.isCached});

  final bool isCached;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final bg = isCached
        ? colors.warning.withValues(alpha: 0.2)
        : colors.success.withValues(alpha: 0.14);
    final fg = isCached ? colors.onSurface : colors.success;
    final icon = isCached ? Icons.history_toggle_off : Icons.sensors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isCached
              ? colors.warning.withValues(alpha: 0.6)
              : colors.success.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            isCached ? l10n.offlineCachedBadge : l10n.commonLive,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
