// Renders the reminder screens to PNG with the real fonts, so a change to them
// can be looked at without an Android device:
//
//   flutter test tool/screenshots.dart --update-goldens
//
// The notification permission dialogs themselves only exist on a phone, so the
// screenshots here show the app's own side of it: the warning on Today and the
// Reminders screen behind it. Habits use letter avatars because the test
// environment has no colour emoji font.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/notifications.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/app.dart';

const _flutter = '/tmp/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync().buffer.asByteData();
  await (FontLoader(family)..addFont(Future.value(bytes))).load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', '$_flutter/Roboto-Regular.ttf');
    await _loadFont('MaterialIcons', '$_flutter/MaterialIcons-Regular.otf');
  });

  testWidgets('reminder warning and reminders screen', (tester) async {
    tester.view.physicalSize = const Size(420, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = memoryDatabase();
    addTearDown(db.close);
    final today = DateTime(2026, 12, 30, 9, 30);
    await db.addHabit(
      HabitsCompanion.insert(
        name: 'Drink water',
        emoji: const Value('W'),
        colorValue: 0xFF3F51B5,
        reminderMinutes: const Value(9 * 60),
        createdAt: Value(DateTime(2026, 12, 1)),
      ),
    );
    await db.addHabit(
      HabitsCompanion.insert(
        name: 'Read 10 pages',
        emoji: const Value('R'),
        colorValue: 0xFF009688,
        reminderMinutes: const Value(21 * 60 + 30),
        createdAt: Value(DateTime(2026, 12, 1)),
      ),
    );
    await db.addHabit(
      HabitsCompanion.insert(
        name: 'Walk',
        emoji: const Value('S'),
        colorValue: 0xFF8BC34A,
        createdAt: Value(DateTime(2026, 12, 1)),
      ),
    );
    await db.setDone(1, '2026-12-30', true);

    final reminders = FakeReminders()
      ..current = const ReminderStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: false,
        batteryOptimizationsIgnored: false,
      );

    await tester.pumpWidget(
      testApp(db: db, reminders: reminders, now: today),
    );
    await settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/reminder_warning.png'),
    );

    await tester.tap(find.byKey(const Key('reminder-warning-fix')));
    await settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/reminder_settings.png'),
    );
  });
}
