import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/data/providers.dart';
import 'package:habit_tracker/notifications.dart';
import 'package:habit_tracker/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'support/app.dart';

void main() {
  group('theme mode', () {
    late AppDatabase db;
    late FakeReminders reminders;

    setUp(() {
      db = memoryDatabase();
      reminders = FakeReminders();
    });
    tearDown(() async => db.close());

    testWidgets('starts on system and follows the phone', (tester) async {
      addTearDown(() => unmount(tester));
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
    });

    testWidgets('picking dark switches the app and saves the choice', (
      tester,
    ) async {
      addTearDown(() => unmount(tester));
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);

      await tester.tap(find.text('Settings'));
      await settle(tester);
      await tester.tap(find.text('Dark'));
      await settle(tester);

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(await tester.runAsync(() => db.setting(themeModeKey)), 'dark');
    });

    testWidgets('a saved choice is picked up on the next launch', (
      tester,
    ) async {
      addTearDown(() => unmount(tester));
      await tester.runAsync(() => db.setSetting(themeModeKey, 'dark'));
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
    });

    testWidgets('dark actually reaches the screen', (tester) async {
      addTearDown(() => unmount(tester));
      await tester.runAsync(() => db.setSetting(themeModeKey, 'dark'));
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);

      final context = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(context).scaffoldBackgroundColor, darkBackground);
    });

    testWidgets('the reminders screen still opens under the settings tab', (
      tester,
    ) async {
      addTearDown(() => unmount(tester));
      await tester.runAsync(
        () => db.addHabit(
          HabitsCompanion.insert(
            name: 'Read',
            colorValue: 0xFF3F51B5,
            reminderMinutes: const Value(9 * 60),
          ),
        ),
      );
      reminders.current = const ReminderStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: true,
        batteryOptimizationsIgnored: true,
      );
      await tester.pumpWidget(testApp(db: db, reminders: reminders));
      await settle(tester);
      expect(find.byKey(const Key('reminder-warning')), findsOneWidget);
    });
  });

  test('both brightnesses come from the same seed and the same radius', () {
    final light = habitTheme(Brightness.light);
    final dark = habitTheme(Brightness.dark);

    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(light.scaffoldBackgroundColor, lightBackground);
    expect(dark.scaffoldBackgroundColor, darkBackground);
    expect(light.cardTheme.color, Colors.white);
    expect(dark.cardTheme.color, isNot(Colors.white));
    expect(
      (light.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
      (dark.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
    );
  });

  test('a database from before the settings table gets it on open', () async {
    final dir = Directory.systemTemp.createTempSync('habitly_migration');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/habits.sqlite');

    // The schema as version 1 shipped it, with one habit in it.
    final raw = sqlite.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE habits (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL DEFAULT '✅',
        color_value INTEGER NOT NULL,
        reminder_minutes INTEGER NULL,
        created_at INTEGER NOT NULL
      );
    ''');
    raw.execute('''
      CREATE TABLE completions (
        habit_id INTEGER NOT NULL REFERENCES habits (id) ON DELETE CASCADE,
        day TEXT NOT NULL,
        PRIMARY KEY (habit_id, day)
      );
    ''');
    raw.execute(
      "INSERT INTO habits (name, color_value, created_at) "
      "VALUES ('Read', ${0xFF3F51B5}, 1767225600)",
    );
    raw.execute('PRAGMA user_version = 1');
    raw.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    expect((await db.allHabits()).single.name, 'Read');
    await db.setSetting(themeModeKey, 'dark');
    expect(await db.setting(themeModeKey), 'dark');
  });
}
