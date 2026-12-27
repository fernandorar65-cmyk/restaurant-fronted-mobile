import 'package:intl/intl.dart';

/// Meses en formato YYYY-MM y fechas en YYYY-MM-DD.

String _pad(int value) => value.toString().padLeft(2, '0');

DateTime _firstDay(String month) {
  final [year, number, ...] = month.split('-').map(int.parse).toList();
  return DateTime(year, number);
}

String toDayKey(DateTime date) => '${date.year}-${_pad(date.month)}-${_pad(date.day)}';

String monthOf(String day) => day.substring(0, 7);

String shiftMonth(String month, int delta) {
  final first = _firstDay(month);
  return monthOf(toDayKey(DateTime(first.year, first.month + delta)));
}

({String from, String to}) monthRange(String month) {
  final first = _firstDay(month);
  return (from: toDayKey(first), to: toDayKey(DateTime(first.year, first.month + 1, 0)));
}

/// El mismo día en [month], o el último si el mes es más corto.
String sameDayIn(String month, String day) {
  final candidate = '$month-${day.substring(8, 10)}';
  final lastDay = monthRange(month).to;
  return candidate.compareTo(lastDay) > 0 ? lastDay : candidate;
}

/// "Octubre de 2026".
String monthLabel(String month) {
  final label = DateFormat("MMMM 'de' y", 'es').format(_firstDay(month));
  return label[0].toUpperCase() + label.substring(1);
}
