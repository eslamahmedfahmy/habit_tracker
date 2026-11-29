import 'package:drift/drift.dart';

import 'database.dart';
import 'stats.dart';

/// Fills an empty database with sample habits and two weeks of history.
/// Only used when the app is started with --dart-define=SEED_DEMO=true
/// (handy for screenshots).
Future<void> seedDemoData(AppDatabase db, DateTime now) async {
  if ((await db.select(db.habits).get()).isNotEmpty) return;
  final start = dateOnly(now).subtract(const Duration(days: 13));
  // name, emoji, color, reminder minutes, pattern (true = done) for days
  // 13 days ago .. today.
  final demo = [
    (
      'Drink 2L of water',
      '💧',
      0xFF3F51B5,
      9 * 60,
      [1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0],
    ),
    (
      'Read 20 pages',
      '📚',
      0xFF009688,
      21 * 60,
      [1, 0, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1, 1, 1],
    ),
    (
      'Morning run',
      '🏃',
      0xFFFF9800,
      7 * 60 + 30,
      [0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0],
    ),
    (
      'Meditate',
      '🧘',
      0xFF9C27B0,
      null,
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0],
    ),
  ];
  for (final d in demo) {
    final id = await db.addHabit(
      HabitsCompanion.insert(
        name: d.$1,
        emoji: Value(d.$2),
        colorValue: d.$3,
        reminderMinutes: Value(d.$4),
        createdAt: Value(start),
      ),
    );
    for (var i = 0; i < d.$5.length; i++) {
      if (d.$5[i] == 1) {
        final day = DateTime(start.year, start.month, start.day + i);
        await db.setDone(id, dayKey(day), true);
      }
    }
  }
}
