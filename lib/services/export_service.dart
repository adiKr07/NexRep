import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/exercise_type.dart';
import '../providers/workout_provider.dart';

String _cell(Object? value) {
  final text = '${value ?? ''}';
  if (text.contains(',') || text.contains('"') || text.contains('\n')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<void> exportWorkoutsCsv() async {
  final rows = <List<Object?>>[
    ['Date', 'Exercise', 'Set', 'Set Type', 'Weight (kg)', 'Reps', 'Time (sec)', 'Volume (kg)'],
  ];

  final workouts = [...workoutManager.workouts]
    ..sort((a, b) => a.date.compareTo(b.date));

  for (final workout in workouts) {
    for (final exercise in workout.exercises) {
      for (var i = 0; i < exercise.sets.length; i++) {
        final set = exercise.sets[i];
        rows.add([
          _date(workout.date),
          exercise.exerciseName,
          i + 1,
          set.type.name,
          set.weight,
          set.reps,
          set.seconds,
          setVolume(exercise.exerciseName, set),
        ]);
      }
    }
  }

  // The BOM at the start makes Excel read the file as UTF-8
  final csv = '\uFEFF${rows.map((r) => r.map(_cell).join(',')).join('\r\n')}';

  final dir = await getTemporaryDirectory();
  final stamp = _date(DateTime.now());
  final file = File('${dir.path}/nexrep_workouts_$stamp.csv');
  await file.writeAsString(csv);

  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: 'Workout data export'),
  );
}