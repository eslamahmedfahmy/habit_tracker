import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifications.dart';
import 'database.dart';
import 'stats.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final habitsProvider = StreamProvider<List<Habit>>(
  (ref) => ref.watch(databaseProvider).watchHabits(),
);

final completionsProvider = StreamProvider<List<Completion>>(
  (ref) => ref.watch(databaseProvider).watchCompletions(),
);

/// habitId -> set of completed day keys.
final doneByHabitProvider = Provider<Map<int, Set<String>>>((ref) {
  final list = ref.watch(completionsProvider).value ?? const [];
  final map = <int, Set<String>>{};
  for (final c in list) {
    map.putIfAbsent(c.habitId, () => <String>{}).add(c.day);
  }
  return map;
});

/// The day shown on the Today screen. Defaults to today.
class SelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(ref.read(nowProvider));
  void select(DateTime d) => state = dateOnly(d);
}

final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(
  SelectedDay.new,
);

/// Clock, overridable in tests. In the app it refreshes itself at midnight,
/// so "today" rolls over even when the app stays open overnight.
final nowProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final timer = Timer(
    DateTime(now.year, now.month, now.day + 1).difference(now),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return now;
});

final remindersProvider = Provider<Reminders>((ref) => NoopReminders());
