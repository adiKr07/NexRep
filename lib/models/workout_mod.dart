import 'exercise_renames.dart';
import 'exercise_type.dart';

class Workout {
  final DateTime date;
  final List<ExerciseEntry> exercises;
  final DateTime? startedAt;
  final DateTime? endedAt;

  Workout({
    required this.date,
    required this.exercises,
    this.startedAt,
    this.endedAt,
  });

  int get totalSets =>
      exercises.fold(0, (total, exercise) => total + exercise.sets.length);

  int get totalReps => exercises.fold(
    0,
    (total, exercise) =>
        total + exercise.sets.fold(0, (sum, set) => sum + set.reps),
  );

  double get totalVolume => exercises.fold(
    0.0,
    (t, e) =>
        t + e.sets.fold(0.0, (s, set) => s + setVolume(e.exerciseName, set)),
  );

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'startedAt': startedAt?.toIso8601String(),
      'endedAt': endedAt?.toIso8601String(),
      'exercises': exercises.map((exercise) => exercise.toJson()).toList(),
    };
  }

  factory Workout.fromJson(Map<String, dynamic> json) {
    return Workout(
      date: DateTime.parse(json['date'] as String),
      startedAt: json['startedAt'] == null
          ? null
          : DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
      exercises: (json['exercises'] as List)
          .map((exercise) => ExerciseEntry.fromJson(exercise))
          .toList(),
    );
  }
}

class ExerciseEntry {
  final String exerciseName;
  final List<WorkoutSet> sets;

  ExerciseEntry({required this.exerciseName, required this.sets});

  Map<String, dynamic> toJson() {
    return {
      'exerciseName': exerciseName,
      'sets': sets.map((s) => s.toJson()).toList(),
    };
  }

  factory ExerciseEntry.fromJson(Map<String, dynamic> json) {
    return ExerciseEntry(
      exerciseName: currentExerciseName(json['exerciseName'] as String),
      sets: (json['sets'] as List)
          .map((set) => WorkoutSet.fromJson(set))
          .toList(),
    );
  }
}

enum WorkoutSetType { warmUp, normal, failure, drop }

class WorkoutSet {
  int reps;
  double weight;
  bool isCompleted;
  WorkoutSetType type;
  int seconds;

  WorkoutSet({
    this.reps = 0,
    this.weight = 0,
    this.seconds = 0,
    this.isCompleted = false,
    this.type = WorkoutSetType.normal,
  });

  Map<String, dynamic> toJson() {
    return {
      'reps': reps,
      'weight': weight,
      'isCompleted': isCompleted,
      'type': type.name,
      'seconds': seconds,
    };
  }

  factory WorkoutSet.fromJson(Map<String, dynamic> json) {
    return WorkoutSet(
      reps: json['reps'] as int,
      weight: (json['weight'] as num).toDouble(),
      isCompleted: json['isCompleted'] as bool? ?? false,
      type: WorkoutSetType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => WorkoutSetType.normal,
      ),
      seconds: json['seconds'] as int? ?? 0,
    );
  }
}
