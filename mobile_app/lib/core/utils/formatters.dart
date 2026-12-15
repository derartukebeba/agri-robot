import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static String number(double? value) {
    if (value == null) return '--';
    return value.toStringAsFixed(1);
  }

  static String lastSeen(DateTime? lastSeen, {DateTime? now}) {
    if (lastSeen == null) return 'Never seen';
    final current = now ?? DateTime.now();
    final diff = current.difference(lastSeen.toLocal());
    if (diff.inSeconds < 60) return 'Last seen just now';
    if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes} min ago';
    if (diff.inHours < 24) return 'Last seen ${diff.inHours} hr ago';
    return 'Last seen ${DateFormat('dd MMM, HH:mm').format(lastSeen.toLocal())}';
  }

  static String alertTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime.toLocal());
  }

  static String dayLabel(DateTime dateTime, {DateTime? now}) {
    final local = dateTime.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final dateOnly = DateTime(local.year, local.month, local.day);
    final today = DateTime(ref.year, ref.month, ref.day);
    final diffDays = today.difference(dateOnly).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(local);
  }

  static String chartAxisTime(DateTime dateTime, String range) {
    final local = dateTime.toLocal();
    final pattern = (range == '1h' || range == '24h') ? 'HH:mm' : 'dd MMM';
    return DateFormat(pattern).format(local);
  }

  static String chartTooltipTime(DateTime dateTime) {
    return DateFormat('dd MMM, HH:mm').format(dateTime.toLocal());
  }

  static String commandTime(DateTime dateTime) {
    return DateFormat('dd MMM, HH:mm:ss').format(dateTime.toLocal());
  }
}
