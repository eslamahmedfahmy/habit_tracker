import 'package:intl/intl.dart';

final _fmt = DateFormat('yyyy-MM-dd');

String dayKey(DateTime d) => _fmt.format(d);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Current streak: consecutive days ending today (or yesterday if today is
/// not done yet) on which the habit was completed.
int currentStreak(Set<String> doneDays, DateTime today) {
  var d = dateOnly(today);
  if (!doneDays.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (doneDays.contains(dayKey(d))) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

int bestStreak(Set<String> doneDays) {
  if (doneDays.isEmpty) return 0;
  final days = doneDays.map(DateTime.parse).toList()..sort();
  var best = 1, run = 1;
  for (var i = 1; i < days.length; i++) {
    final diff = DateTime(days[i].year, days[i].month, days[i].day)
        .difference(
          DateTime(days[i - 1].year, days[i - 1].month, days[i - 1].day),
        )
        .inDays;
    run = diff == 1 ? run + 1 : 1;
    if (run > best) best = run;
  }
  return best;
}

/// Share (0..1) of habit-days completed over the last [days] days, counting
/// a habit only from the day it was created.
double completionRate({
  required Map<int, DateTime> createdAt,
  required Map<int, Set<String>> done,
  required DateTime today,
  int days = 7,
}) {
  var possible = 0, hit = 0;
  for (final e in createdAt.entries) {
    final start = dateOnly(e.value);
    for (var i = 0; i < days; i++) {
      final d = DateTime(today.year, today.month, today.day - i);
      if (d.isBefore(start)) continue;
      possible++;
      if (done[e.key]?.contains(dayKey(d)) ?? false) hit++;
    }
  }
  return possible == 0 ? 0 : hit / possible;
}
