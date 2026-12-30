import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/notifications.dart';

import 'support/app.dart';

void main() {
  late AppDatabase db;
  late FakeReminders reminders;

  Widget app() => testApp(db: db, reminders: reminders);

  setUp(() {
    db = memoryDatabase();
    reminders = FakeReminders();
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

  testWidgets('selected day follows the app clock, not the device clock', (
    tester,
  ) async {
    addTearDown(() => unmount(tester));
    await tester.pumpWidget(
      testApp(db: db, reminders: reminders, now: DateTime(2031, 3, 4, 10)),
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
    reminders.current = const ReminderStatus(
      notificationsAllowed: false,
      exactAlarmsAllowed: true,
      batteryOptimizationsIgnored: true,
    );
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
