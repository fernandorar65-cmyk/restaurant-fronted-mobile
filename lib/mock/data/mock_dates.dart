/// Las sedes de ejemplo están en Lima (UTC-5 todo el año).
const Duration _limaOffset = Duration(hours: 5);

/// Medianoche en Lima, como instante UTC, [daysAgo] días antes de [now].
DateTime limaMidnight(DateTime now, {int daysAgo = 0}) {
  final local = now.toUtc().subtract(_limaOffset);
  return DateTime.utc(local.year, local.month, local.day - daysAgo).add(_limaOffset);
}

/// Fecha en Lima, YYYY-MM-DD.
String limaDateKey(DateTime instant) => instant.toUtc().subtract(_limaOffset).toIso8601String().substring(0, 10);
