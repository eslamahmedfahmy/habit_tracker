import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('add, toggle and read completions', () async {
    final id = await db.addHabit(
      HabitsCompanion.insert(name: 'Read', colorValue: 0xFF3F51B5),
    );
    await db.setDone(id, '2026-11-29', true);
    await db.setDone(id, '2026-11-29', true); // idempotent
    expect((await db.watchCompletions().first).length, 1);
    await db.setDone(id, '2026-11-29', false);
    expect(await db.watchCompletions().first, isEmpty);
  });

  test('deleting a habit deletes its completions', () async {
    final id = await db.addHabit(
      HabitsCompanion.insert(name: 'Run', colorValue: 0xFF009688),
    );
    await db.setDone(id, '2026-11-28', true);
    await db.deleteHabit(id);
    expect(await db.watchHabits().first, isEmpty);
    expect(await db.watchCompletions().first, isEmpty);
  });

  test('reminder time round trips and can be cleared', () async {
    final id = await db.addHabit(
      HabitsCompanion.insert(
        name: 'Water',
        colorValue: 0xFFE91E63,
        reminderMinutes: const Value(480),
      ),
    );
    var h = (await db.watchHabits().first).single;
    expect(h.reminderMinutes, 480);
    await db.updateHabit(h.copyWith(reminderMinutes: const Value(null)));
    h = (await db.watchHabits().first).single;
    expect(h.id, id);
    expect(h.reminderMinutes, isNull);
  });
}
