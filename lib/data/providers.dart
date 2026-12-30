import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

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

/// Habits that have a daily reminder, in the shape the reminder layer wants.
final habitRemindersProvider = Provider<List<HabitReminder>>((ref) {
  final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
  return [
    for (final h in habits)
      if (h.reminderMinutes != null)
        HabitReminder(
          habitId: h.id,
          title: h.name,
          minutes: h.reminderMinutes!,
        ),
  ];
});

/// What the phone currently allows. Re-read whenever a permission changes.
final reminderStatusProvider = FutureProvider<ReminderStatus>(
  (ref) => ref.watch(remindersProvider).status(),
);

/// Re-schedules every reminder that should exist. Runs on launch and after the
/// user changes a permission, so a reminder that was dropped starts working
/// again without editing the habit.
Future<void> rescheduleReminders(Reminders reminders, AppDatabase db) async {
  final habits = await db.allHabits();
  await reminders.syncAll([
    for (final h in habits)
      if (h.reminderMinutes != null)
        HabitReminder(
          habitId: h.id,
          title: h.name,
          minutes: h.reminderMinutes!,
        ),
  ]);
}

/// Where the chosen theme is kept between launches.
const themeModeKey = 'themeMode';

/// The theme the user picked. Starts on system and adopts the saved choice as
/// soon as the database answers.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final saved = await ref.read(databaseProvider).setting(themeModeKey);
    final mode = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => null,
    };
    if (mode != null && mode != state) state = mode;
  }

  Future<void> select(ThemeMode mode) async {
    if (mode == state) return;
    state = mode;
    await ref.read(databaseProvider).setSetting(themeModeKey, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
