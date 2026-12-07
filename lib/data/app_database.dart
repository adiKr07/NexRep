import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class SavedWorkouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get payload => text()();
}

class StoredBodyWeights extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get recordedAt => dateTime()();
  RealColumn get weightKg => real()();
}

@DriftDatabase(tables: [AppSettings, SavedWorkouts, StoredBodyWeights])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'fitmeadi'));

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  Future<String?> readValue(String key) async {
    final setting = await (select(
      appSettings,
    )..where((row) => row.key.equals(key))).getSingleOrNull();
    return setting?.value;
  }

  Future<int?> readInt(String key) async {
    final value = await readValue(key);
    if (value == null) return null;

    final parsed = int.tryParse(value);
    if (parsed == null) {
      throw FormatException('Invalid integer stored for "$key".', value);
    }
    return parsed;
  }

  Future<void> writeValues(Map<String, String?> values) async {
    await transaction(() async {
      for (final entry in values.entries) {
        final value = entry.value;
        if (value == null) {
          await (delete(
            appSettings,
          )..where((row) => row.key.equals(entry.key))).go();
        } else {
          await into(appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: entry.key, value: value),
          );
        }
      }
    });
  }

  Future<void> writeInt(String key, int value) =>
      writeValues({key: value.toString()});

  Future<List<String>> readWorkoutPayloads() async {
    final rows = await (select(
      savedWorkouts,
    )..orderBy([(row) => OrderingTerm.asc(row.id)])).get();
    return rows.map((row) => row.payload).toList();
  }

  Future<void> replaceWorkoutPayloads(Iterable<String> payloads) async {
    final rows = payloads
        .map((payload) => SavedWorkoutsCompanion.insert(payload: payload))
        .toList();

    await transaction(() async {
      await delete(savedWorkouts).go();
      if (rows.isNotEmpty) {
        await batch((batch) => batch.insertAll(savedWorkouts, rows));
      }
    });
  }
}

AppDatabase appDatabase = AppDatabase();
