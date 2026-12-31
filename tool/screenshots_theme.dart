// Renders the theme setting to PNG with the real fonts:
//
//   flutter test tool/screenshots_theme.dart --update-goldens
//
// Habit avatars use letters because the test environment has no colour emoji
// font.
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';
import 'package:habit_tracker/data/providers.dart';
import 'package:habit_tracker/main.dart';
import 'package:habit_tracker/notifications.dart';
import 'package:material_ui/material_ui.dart';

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

  testWidgets('theme setting, light and dark', (tester) async {
    tester.view.physicalSize = const Size(420, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    for (final h in [
      ('Drink water', 'W', 0xFF3F51B5, 9 * 60),
      ('Read 10 pages', 'R', 0xFF009688, 21 * 60 + 30),
      ('Walk', 'S', 0xFF8BC34A, null),
    ]) {
      await db.addHabit(
        HabitsCompanion.insert(
          name: h.$1,
          emoji: Value(h.$2),
          colorValue: h.$3,
          reminderMinutes: Value(h.$4),
          createdAt: Value(DateTime(2026, 12, 1)),
        ),
      );
    }
    await db.setDone(1, '2026-12-30', true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          remindersProvider.overrideWithValue(NoopReminders()),
          nowProvider.overrideWithValue(DateTime(2026, 12, 30, 9, 30)),
        ],
        child: const HabitApp(),
      ),
    );
    await _settle(tester);

    await tester.tap(find.text('Settings'));
    await _settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/theme_settings_light.png'),
    );

    await tester.tap(find.byKey(const Key('dark-mode-switch')));
    await _settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/theme_settings_dark.png'),
    );

    await tester.tap(find.text('Today'));
    await _settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/theme_today_dark.png'),
    );
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}
