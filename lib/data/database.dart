import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get emoji => text().withDefault(const Constant('✅'))();
  IntColumn get colorValue => integer()();
  // Minutes after midnight for the daily reminder, null = no reminder.
  IntColumn get reminderMinutes => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Completions extends Table {
  IntColumn get habitId =>
      integer().references(Habits, #id, onDelete: KeyAction.cascade)();
  // Local calendar day, formatted yyyy-MM-dd.
  TextColumn get day => text()();
  @override
  Set<Column> get primaryKey => {habitId, day};
}

@DriftDatabase(tables: [Habits, Completions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'habits',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Stream<List<Habit>> watchHabits() =>
      (select(habits)..orderBy([(h) => OrderingTerm.asc(h.id)])).watch();

  Stream<List<Completion>> watchCompletions() => select(completions).watch();

  Future<int> addHabit(HabitsCompanion h) => into(habits).insert(h);

  Future<List<Habit>> allHabits() => select(habits).get();

  Future<void> updateHabit(Habit h) => update(habits).replace(h);

  Future<void> deleteHabit(int id) =>
      (delete(habits)..where((h) => h.id.equals(id))).go();

  Future<void> setDone(int habitId, String day, bool done) async {
    if (done) {
      await into(completions).insertOnConflictUpdate(
        CompletionsCompanion.insert(habitId: habitId, day: day),
      );
    } else {
      await (delete(
        completions,
      )..where((c) => c.habitId.equals(habitId) & c.day.equals(day))).go();
    }
  }
}
