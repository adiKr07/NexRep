import 'package:drift/native.dart';
import 'package:fitmeadi/data/app_database.dart';

final _testDatabase = AppDatabase.forTesting(NativeDatabase.memory());

Future<void> resetTestDatabase() async {
  appDatabase = _testDatabase;
  await _testDatabase.transaction(() async {
    await _testDatabase.delete(_testDatabase.appSettings).go();
    await _testDatabase.delete(_testDatabase.savedWorkouts).go();
    await _testDatabase.delete(_testDatabase.storedBodyWeights).go();
  });
}
