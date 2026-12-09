import 'workout_mod.dart';

enum ExerciseKind { weighted, repsOnly, timed, assisted }

const _repsOnly = {'Push Ups', 'Pull Up', 'Chin Up', 'Bench Dip','Hip Thrust','Lunges','Walking Lunges','Squat (BodyWeight)','Standing Calf Raise'};
const _timed = {'Dead Hang','Wall Sit'};
const _assisted = {'Pull Up Assisted', 'Chin Up Assisted','Chest Dips Assisted'};

ExerciseKind kindOf(String name) {
  if (_repsOnly.contains(name)) return ExerciseKind.repsOnly;
  if (_timed.contains(name)) return ExerciseKind.timed;
  if (_assisted.contains(name)) return ExerciseKind.assisted;
  return ExerciseKind.weighted;
}

// Sets are only compared within the same "bucket": the same weight for
// weighted/assisted exercises, one bucket for reps-only and timed ones.
double _bucket(ExerciseKind kind, WorkoutSet s) =>
    (kind == ExerciseKind.weighted || kind == ExerciseKind.assisted)
        ? s.weight
        : 0;

int _score(ExerciseKind kind, WorkoutSet s) =>
    kind == ExerciseKind.timed ? s.seconds : s.reps;

bool _counts(ExerciseKind kind, WorkoutSet s) =>
    s.type != WorkoutSetType.warmUp && _score(kind, s) > 0;

bool isPr(ExerciseKind kind, WorkoutSet set, List<WorkoutSet> current,
    Iterable<WorkoutSet> history) {
  if (!set.isCompleted || !_counts(kind, set)) return false;
  final bucket = _bucket(kind, set);
  final score = _score(kind, set);

  // Must beat everything done before at this weight (a new weight counts)
  for (final s in history) {
    if (_counts(kind, s) &&
        _bucket(kind, s) == bucket &&
        _score(kind, s) >= score) {
      return false;
    }
  }
  // Within today's workout only the best set at that weight is gold
  final index = current.indexOf(set);
  for (var i = 0; i < current.length; i++) {
    final o = current[i];
    if (i == index ||
        !o.isCompleted ||
        !_counts(kind, o) ||
        _bucket(kind, o) != bucket) {
      continue;
    }
    final os = _score(kind, o);
    if (os > score || (os == score && i < index)) return false;
  }
  return true;
}

bool isSetFilled(String name, WorkoutSet s) => switch (kindOf(name)) {
  ExerciseKind.weighted => s.reps > 0 && s.weight > 0,
  ExerciseKind.timed => s.seconds > 0,
  _ => s.reps > 0,
};

String formatSeconds(int total) {
  final m = total ~/ 60, s = total % 60;
  return m == 0 ? '${s}s' : '${m}m ${s.toString().padLeft(2, '0')}s';
}

String setSummary(String name, WorkoutSet s) {
  final w = s.weight.toStringAsFixed(s.weight % 1 == 0 ? 0 : 1);
  return switch (kindOf(name)) {
    ExerciseKind.weighted => '$w kg × ${s.reps} reps',
    ExerciseKind.assisted => '${s.reps} reps @ $w kg assist',
    ExerciseKind.repsOnly => '${s.reps} reps',
    ExerciseKind.timed => formatSeconds(s.seconds),
  };
}

// Volume only exists for weighted exercises
double setVolume(String name, WorkoutSet s) =>
    kindOf(name) == ExerciseKind.weighted ? s.reps * s.weight : 0;

// True if no earlier set at the same weight (or any set, for reps-only/timed) beat this one
bool isAllTimeBest(ExerciseKind kind, WorkoutSet set, Iterable<WorkoutSet> history) =>
    _counts(kind, set) &&
    !history.any((s) =>
        _counts(kind, s) &&
        _bucket(kind, s) == _bucket(kind, set) &&
        _score(kind, s) > _score(kind, set));

// Meme ranges per exercise (value, limits). Tier = first limit the value is under.
const Map<String, List<num>> _memeLimits = {
  'Push Ups': [15, 30, 50],
  'Pull Up': [4, 8, 12],
  'Chin Up': [4, 8, 12],
  'Bench Dip': [10, 20, 30],
  'Hip Thrust': [10, 20, 30],
  'Lunges': [12, 20, 30],
  'Walking Lunges': [20, 40, 60],
  'Squat (BodyWeight)': [15, 30, 50],
  'Standing Calf Raise': [15, 30, 50],
  'Dead Hang': [20, 45, 90],
  'Wall Sit': [30, 60, 90],
  'Pull Up Assisted': [-40, -25, -10],
  'Chin Up Assisted': [-40, -25, -10],
  'Chest Dips Assisted': [-40, -25, -10],
};

(num, List<num>) memeScale(String name, WorkoutSet s) {
  final kind = kindOf(name);
  final value = switch (kind) {
    ExerciseKind.weighted => s.weight * s.reps,
    ExerciseKind.repsOnly => s.reps,
    ExerciseKind.timed => s.seconds,
    ExerciseKind.assisted => -s.weight, // less assistance = higher
  };
  final fallback = switch (kind) {
    ExerciseKind.weighted => [100, 200, 500],
    ExerciseKind.repsOnly => [3, 5, 10],
    ExerciseKind.timed => [30, 60, 90],
    ExerciseKind.assisted => [-50, -30, -10],
  };
  return (value, _memeLimits[name] ?? fallback);
}