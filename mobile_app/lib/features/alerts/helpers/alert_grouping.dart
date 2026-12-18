import '../../../l10n/app_localizations.dart';
import '../models/alert_item.dart';
import '../../../core/utils/formatters.dart';

class AlertDayGroup {
  const AlertDayGroup({
    required this.label,
    required this.items,
  });

  final String label;
  final List<AlertItem> items;
}

List<AlertDayGroup> groupAlertsByDay(
  List<AlertItem> alerts, {
  DateTime? now,
  AppLocalizations? l10n,
}) {
  final sorted = [...alerts]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final groups = <String, List<AlertItem>>{};

  for (final alert in sorted) {
    final label = l10n != null
        ? Formatters.dayLabelLocalized(alert.createdAt, l10n, now: now)
        : Formatters.dayLabel(alert.createdAt, now: now);
    groups.putIfAbsent(label, () => []).add(alert);
  }

  return groups.entries
      .map((entry) => AlertDayGroup(label: entry.key, items: entry.value))
      .toList();
}
