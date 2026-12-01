import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:material_ui/material_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/data/providers.dart';
import 'package:habit_tracker/main.dart';
import 'package:habit_tracker/notifications.dart';

class _FakeReminders extends NoopReminders {
  final scheduled = <int, int>{};
  bool granted = true;
  @override
  Future<bool> requestPermission() async => granted;
  @override
  Future<void> schedule(int id, String title, int minutes) async =>
      scheduled[id] = minutes;
}

void main() {
  late AppDatabase db;
  late _FakeReminders reminders;

  Widget app() => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      remindersProvider.overrideWithValue(reminders),
      nowProvider.overrideWithValue(DateTime(2026, 11, 29, 10)),
    ],
    child: const HabitApp(),
  );

  setUp(() {
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    reminders = _FakeReminders();
  });
  tearDown(() async {
    await db.close();
  });

  testWidgets('empty state, add a habit, check it off', (tester) async {
    addTearDown(() => unmount(tester));
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('No habits yet'), findsOneWidget);

    await tester.tap(find.text('Habits'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('add-habit')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('habit-name')), 'Drink water');
    await tester.tap(find.byKey(const Key('habit-save')));
    await settle(tester);
    expect(find.text('Drink water'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await settle(tester);
    expect(find.text('0/1'), findsOneWidget);
    await tester.tap(find.text('Drink water'));
    await settle(tester);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('1 day streak'), findsOneWidget);
  });

  testWidgets('selected day follows the app clock, not the device clock',
      (tester) async {
    addTearDown(() => unmount(tester));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          remindersProvider.overrideWithValue(reminders),
          nowProvider.overrideWithValue(DateTime(2031, 3, 4, 10)),
        ],
        child: const HabitApp(),
      ),
    );
    await settle(tester);
    expect(find.text('March 4, 2031'), findsOneWidget);
  });

  testWidgets('empty name is rejected', (tester) async {
    addTearDown(() => unmount(tester));
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Habits'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('add-habit')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('habit-save')));
    await settle(tester);
    expect(find.text('Give your habit a name'), findsOneWidget);
    expect(await tester.runAsync(() => db.watchHabits().first), isEmpty);
  });

  testWidgets('setting a reminder schedules it', (tester) async {
    addTearDown(() => unmount(tester));
    await db.addHabit(
      HabitsCompanion.insert(name: 'Read', colorValue: 0xFF3F51B5),
    );
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Habits'));
    await settle(tester);
    await tester.tap(find.text('Read'));
    await settle(tester);
    await tester.tap(find.text('Set'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('habit-save')));
    await settle(tester);
    expect(reminders.scheduled.values.single, 9 * 60);
    expect(find.textContaining('notifications are off'), findsNothing);
  });

  testWidgets('denied notification permission shows a snackbar', (
    tester,
  ) async {
    addTearDown(() => unmount(tester));
    reminders.granted = false;
    await db.addHabit(
      HabitsCompanion.insert(name: 'Read', colorValue: 0xFF3F51B5),
    );
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Habits'));
    await settle(tester);
    await tester.tap(find.text('Read'));
    await settle(tester);
    await tester.tap(find.text('Set'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('habit-save')));
    await settle(tester);
    expect(find.textContaining('notifications are off'), findsOneWidget);
    expect(reminders.scheduled.values.single, 9 * 60);
  });
}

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
