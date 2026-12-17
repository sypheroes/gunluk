import 'package:intl/intl.dart';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// İki gün arasındaki takvim günü farkı (b - a).
int daysBetween(DateTime a, DateTime b) {
  return DateTime.utc(b.year, b.month, b.day)
      .difference(DateTime.utc(a.year, a.month, a.day))
      .inDays;
}

int dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

String fmtTime(DateTime d) => DateFormat('HH:mm').format(d);

/// "17 Aralık 2026, Perşembe"
String fmtFullDate(DateTime d) =>
    DateFormat('d MMMM y, EEEE', 'tr_TR').format(d);

/// "17 Ara 2026"
String fmtShortDate(DateTime d) => DateFormat('d MMM y', 'tr_TR').format(d);

String fmtFileDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// "Bugün", "Dün" ya da null.
String? dayLabel(DateTime d, DateTime today) {
  final diff = daysBetween(d, today);
  if (diff == 0) return 'Bugün';
  if (diff == 1) return 'Dün';
  return null;
}

String fmtDuration(Duration d) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// "Aralık 2026"
String fmtMonthYear(DateTime d) => DateFormat('MMMM y', 'tr_TR').format(d);

/// "17 Aralık, Perşembe" (başka yıldaysa yılıyla), Bugün/Dün öneki.
String fmtDayRow(DateTime d, DateTime today) {
  final base = d.year == today.year
      ? DateFormat('d MMMM, EEEE', 'tr_TR').format(d)
      : DateFormat('d MMMM y, EEEE', 'tr_TR').format(d);
  final label = dayLabel(d, today);
  return label == null ? base : '$label · $base';
}
