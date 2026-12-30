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

/// Small key/value store for app preferences that are not about a habit.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Habits, Completions, Settings])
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v2 added the settings table; habits and completions are untouched.
      if (from < 2) await m.createTable(settings);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<String?> setting(String key) => (select(
    settings,
  )..where((s) => s.key.equals(key))).map((s) => s.value).getSingleOrNull();

  Future<void> setSetting(String key, String value) => into(settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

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
