import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../models/exercise_renames.dart';
import '../models/exercise_type.dart';
import '../models/workout_mod.dart';
import '../providers/workout_provider.dart';

class ImportResult {
  final int addedSets;
  final int skippedRows;
  const ImportResult(this.addedSets, this.skippedRows);
}

List<List<String>> _parseCsv(String text) {
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  final firstLine = text.split('\n').first;
  final delimiter =
      firstLine.contains(';') && !firstLine.contains(',') ? ';' : ',';

  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;

  void endRow() {
    row.add(cell.toString());
    cell.clear();
    if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        cell.write(c);
      }
    } else if (c == '"') {
      inQuotes = true;
    } else if (c == delimiter) {
      row.add(cell.toString());
      cell.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
    } else {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

DateTime? _parseDate(String raw) {
  final m = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(raw.trim());
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime(y, mo, d);
}

// Returns null if the user cancelled the file picker.
Future<ImportResult?> importWorkoutsCsv() async {
  final file = await FilePicker.pickFile();
  if (file == null) return null;

  final bytes = await file.readAsBytes();

  final rows = _parseCsv(utf8.decode(bytes, allowMalformed: true));
  if (rows.isEmpty ||
      rows.first.length < 7 ||
      rows.first[0].trim().toLowerCase() != 'date' ||
      rows.first[1].trim().toLowerCase() != 'exercise') {
    throw const FormatException(
      'This file is not in the expected format. Use a file exported from this app.',
    );
  }

  // date -> exercise name -> sets (insertion order kept)
  final grouped = <DateTime, Map<String, List<WorkoutSet>>>{};
  var skipped = 0;

  for (final r in rows.skip(1)) {
    if (r.length < 7) {
      skipped++;
      continue;
    }
    final date = _parseDate(r[0]);
    final name = currentExerciseName(r[1].trim());
    final weight = double.tryParse(r[4].trim());
    final reps = double.tryParse(r[5].trim())?.round();
    final seconds = double.tryParse(r[6].trim())?.round();

    if (date == null ||
        name.isEmpty ||
        weight == null ||
        reps == null ||
        seconds == null) {
      skipped++;
      continue;
    }

    final set = WorkoutSet(
      weight: weight,
      reps: reps,
      seconds: seconds,
      isCompleted: true,
      type: WorkoutSetType.values.firstWhere(
        (t) => t.name == r[3].trim(),
        orElse: () => WorkoutSetType.normal,
      ),
    );
    if (!isSetFilled(name, set)) {
      skipped++;
      continue;
    }
    grouped.putIfAbsent(date, () => {}).putIfAbsent(name, () => []).add(set);
  }

  final workouts = [
    for (final day in grouped.entries)
      Workout(
        date: day.key,
        exercises: [
          for (final ex in day.value.entries)
            ExerciseEntry(exerciseName: ex.key, sets: ex.value),
        ],
      ),
  ];

  final added = await workoutManager.importWorkouts(workouts);
  return ImportResult(added, skipped);
}