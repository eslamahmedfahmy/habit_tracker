import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/data/providers.dart';
import 'package:habit_tracker/main.dart';
import 'package:habit_tracker/notifications.dart';

/// Reminders that record what the app asked for instead of touching the OS.
class FakeReminders extends NoopReminders {
  final scheduled = <int, int>{};
  final cancelled = <int>[];
  final opened = <ReminderSetting>[];
  final syncs = <List<HabitReminder>>[];

  /// What `status()` and `requestPermission()` report.
  ReminderStatus current = const ReminderStatus.allowed();

  /// When set, `openSettings()` switches to this state, the way the user
  /// turning a permission on in system settings would.
  ReminderStatus? statusAfterOpen;

  @override
  Future<ReminderStatus> status() async => current;

  @override
  Future<ReminderStatus> requestPermission() async => current;

  @override
  Future<void> schedule(int habitId, String title, int minutes) async =>
      scheduled[habitId] = minutes;

  @override
  Future<void> cancel(int habitId) async => cancelled.add(habitId);

  @override
  Future<void> syncAll(List<HabitReminder> reminders) async =>
      syncs.add(reminders);

  @override
  Future<void> openSettings(ReminderSetting setting) async {
    opened.add(setting);
    if (statusAfterOpen != null) current = statusAfterOpen!;
  }
}

AppDatabase memoryDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Widget testApp({
  required AppDatabase db,
  required Reminders reminders,
  DateTime? now,
}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(db),
    remindersProvider.overrideWithValue(reminders),
    nowProvider.overrideWithValue(now ?? DateTime(2026, 11, 29, 10)),
  ],
  child: const HabitApp(),
);

/// Drift streams resolve on the real event loop, so give it a moment between
/// frames instead of using pumpAndSettle.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await settle(tester);
}
