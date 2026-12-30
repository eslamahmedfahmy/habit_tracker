import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/notifications.dart';

import 'support/app.dart';

void main() {
  group('nextReminderTime', () {
    test('uses today when the time is still ahead', () {
      expect(
        nextReminderTime(DateTime(2026, 12, 30, 8), 9 * 60),
        DateTime(2026, 12, 30, 9),
      );
    });

    test('rolls to tomorrow once the time has passed', () {
      expect(
        nextReminderTime(DateTime(2026, 12, 30, 10), 9 * 60),
        DateTime(2026, 12, 31, 9),
      );
    });

    test('rolls to tomorrow when it is exactly the reminder time', () {
      expect(
        nextReminderTime(DateTime(2026, 12, 30, 9), 9 * 60),
        DateTime(2026, 12, 31, 9),
      );
    });

    test('keeps the wall clock across a month boundary', () {
      expect(
        nextReminderTime(DateTime(2026, 12, 31, 23), 22 * 60 + 30),
        DateTime(2027, 1, 1, 22, 30),
      );
    });

    test('a midnight reminder is the next midnight', () {
      expect(
        nextReminderTime(DateTime(2026, 12, 30, 18), 0),
        DateTime(2026, 12, 31),
      );
    });
  });

  group('ReminderStatus', () {
    test('canRemind needs only the notification permission', () {
      expect(
        const ReminderStatus(
          notificationsAllowed: true,
          exactAlarmsAllowed: false,
          batteryOptimizationsIgnored: false,
        ).canRemind,
        isTrue,
      );
      expect(
        const ReminderStatus(
          notificationsAllowed: false,
          exactAlarmsAllowed: true,
          batteryOptimizationsIgnored: true,
        ).canRemind,
        isFalse,
      );
    });

    test('hasIssue is false only when everything is allowed', () {
      expect(const ReminderStatus.allowed().hasIssue, isFalse);
      expect(
        const ReminderStatus(
          notificationsAllowed: true,
          exactAlarmsAllowed: false,
          batteryOptimizationsIgnored: true,
        ).hasIssue,
        isTrue,
      );
      expect(
        const ReminderStatus(
          notificationsAllowed: true,
          exactAlarmsAllowed: true,
          batteryOptimizationsIgnored: false,
        ).hasIssue,
        isTrue,
      );
    });
  });

  group('reminder warning', () {
    late AppDatabase db;
    late FakeReminders reminders;

    setUp(() {
      db = memoryDatabase();
      reminders = FakeReminders();
    });
    tearDown(() async => db.close());

    Future<void> addHabitWithReminder() => db.addHabit(
      HabitsCompanion.insert(
        name: 'Read',
        colorValue: 0xFF3F51B5,
        reminderMinutes: const Value(9 * 60),
      ),
    );

    testWidgets('shown when notifications are off', (tester) async {
      addTearDown(() => unmount(tester));
      await addHabitWithReminder();
      reminders.current = const ReminderStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: true,
        batteryOptimizationsIgnored: true,
      );
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      expect(find.byKey(const Key('reminder-warning')), findsOneWidget);
      expect(find.text('Notifications are off'), findsOneWidget);
    });

    testWidgets('names a delayed alarm as the problem', (tester) async {
      addTearDown(() => unmount(tester));
      await addHabitWithReminder();
      reminders.current = const ReminderStatus(
        notificationsAllowed: true,
        exactAlarmsAllowed: false,
        batteryOptimizationsIgnored: true,
      );
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      expect(find.text('Reminders can arrive late'), findsOneWidget);
    });

    testWidgets('hidden when the phone allows reminders', (tester) async {
      addTearDown(() => unmount(tester));
      await addHabitWithReminder();
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      expect(find.byKey(const Key('reminder-warning')), findsNothing);
    });

    testWidgets('hidden when no habit has a reminder', (tester) async {
      addTearDown(() => unmount(tester));
      await db.addHabit(
        HabitsCompanion.insert(name: 'Read', colorValue: 0xFF3F51B5),
      );
      reminders.current = const ReminderStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: true,
        batteryOptimizationsIgnored: true,
      );
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      expect(find.byKey(const Key('reminder-warning')), findsNothing);
    });

    testWidgets('Fix opens the reminders sheet', (tester) async {
      addTearDown(() => unmount(tester));
      await addHabitWithReminder();
      reminders.current = const ReminderStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: true,
        batteryOptimizationsIgnored: true,
      );
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      await tester.tap(find.byKey(const Key('reminder-warning-fix')));
      await settle(tester);
      expect(find.byKey(const Key('issue-notifications')), findsOneWidget);
      expect(find.text('Turn on'), findsOneWidget);
    });

    testWidgets('turning notifications on reschedules every reminder', (
      tester,
    ) async {
      addTearDown(() => unmount(tester));
      await addHabitWithReminder();
      reminders.current = const ReminderStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: true,
        batteryOptimizationsIgnored: true,
      );
      reminders.statusAfterOpen = const ReminderStatus.allowed();
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      await tester.tap(find.byKey(const Key('reminder-warning-fix')));
      await settle(tester);
      await tester.tap(find.text('Turn on'));
      await settle(tester);

      expect(reminders.opened, [ReminderSetting.notifications]);
      expect(reminders.syncs.single.single.habitId, isNotNull);
      expect(reminders.syncs.single.single.minutes, 9 * 60);
      expect(find.byKey(const Key('issue-none')), findsOneWidget);
    });
  });
}
