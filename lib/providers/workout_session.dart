import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/workout_mod.dart';
import '../services/timer_notification_service.dart';
import 'workout_provider.dart';

class WorkoutSession extends ChangeNotifier {
  static const String _activeWorkoutKey = 'active_workout';

  WorkoutSession({WorkoutManager? manager})
    : _workoutManager = manager ?? workoutManager;

  final WorkoutManager _workoutManager;

  Workout? _activeWorkout;
  Timer? _ticker;
  Future<void> _persistence = Future<void>.value();

  Workout? get activeWorkout => _activeWorkout;
  bool get isActive => _activeWorkout != null;

  DateTime? get startedAt => _activeWorkout?.startedAt;

  Duration get elapsed {
    final start = startedAt;
    if (start == null) return Duration.zero;
    final duration = DateTime.now().difference(start);
    return duration.isNegative ? Duration.zero : duration;
  }

  Future<void> restore() async {
    final savedWorkout = await appDatabase.readValue(_activeWorkoutKey);
    if (savedWorkout == null) return;

    final workout = Workout.fromJson(
      jsonDecode(savedWorkout) as Map<String, dynamic>,
    );
    if (workout.startedAt == null || workout.endedAt != null) {
      await appDatabase.writeValues({_activeWorkoutKey: null});
      return;
    }

    _activeWorkout = workout;
    _startTicker();
    notifyListeners();
    unawaited(
      TimerNotificationService.instance.startWorkout(workout.startedAt!),
    );
  }

  Future<void> startWorkout() async {
    if (isActive) return;

    final start = DateTime.now();
    _activeWorkout = Workout(date: start, startedAt: start, exercises: []);
    _startTicker();
    notifyListeners();
    await _persist();
    await TimerNotificationService.instance.startWorkout(start);
  }

  Future<bool> addExercise(String exerciseName) async {
    final workout = _activeWorkout;
    if (workout == null ||
        workout.exercises.any(
          (exercise) => exercise.exerciseName == exerciseName,
        )) {
      return false;
    }

    workout.exercises.add(ExerciseEntry(exerciseName: exerciseName, sets: []));
    notifyListeners();
    await _persist();
    return true;
  }

  Future<void> removeExercise(ExerciseEntry exercise) async {
    final workout = _activeWorkout;
    if (workout == null || !workout.exercises.remove(exercise)) return;

    notifyListeners();
    await _persist();
  }

  Future<void> addSet(ExerciseEntry exercise) async {
    if (_activeWorkout?.exercises.contains(exercise) != true) return;

    exercise.sets.add(WorkoutSet());
    notifyListeners();
    await _persist();
  }

  Future<void> removeSet(ExerciseEntry exercise, WorkoutSet set) async {
    if (_activeWorkout?.exercises.contains(exercise) != true ||
        !exercise.sets.remove(set)) {
      return;
    }

    notifyListeners();
    await _persist();
  }

  Future<void> updateSet(
    ExerciseEntry exercise,
    WorkoutSet set, {
    required int reps,
    required double weight,
    int seconds = 0,
  }) async {
    if (_activeWorkout?.exercises.contains(exercise) != true ||
        !exercise.sets.contains(set)) {
      return;
    }

    set
      ..reps = reps
      ..weight = weight
      ..seconds = seconds;
    notifyListeners();
    await _persist();
  }

  Future<void> updateSetType(
    ExerciseEntry exercise,
    WorkoutSet set,
    WorkoutSetType type,
  ) async {
    if (_activeWorkout?.exercises.contains(exercise) != true ||
        !exercise.sets.contains(set)) {
      return;
    }

    set.type = type;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleSetCompletion(
    ExerciseEntry exercise,
    WorkoutSet set,
  ) async {
    if (_activeWorkout?.exercises.contains(exercise) != true ||
        !exercise.sets.contains(set)) {
      return;
    }

    set.isCompleted = !set.isCompleted;
    notifyListeners();
    await _persist();
  }

  Future<void> discardWorkout() async {
    if (_activeWorkout == null) return;

    _activeWorkout = null;
    _stopTicker();
    await _persist();
    await TimerNotificationService.instance.stopWorkout();
    notifyListeners();
  }

  Future<Workout?> finishWorkout() async {
    final activeWorkout = _activeWorkout;
    if (activeWorkout == null) return null;

    final completedWorkout = Workout(
      date: activeWorkout.date,
      startedAt: activeWorkout.startedAt,
      endedAt: DateTime.now(),
      exercises: activeWorkout.exercises,
    );
    await _workoutManager.addCompletedWorkout(completedWorkout);

    _activeWorkout = null;
    _stopTicker();
    await _persist();
    await TimerNotificationService.instance.stopWorkout();
    notifyListeners();
    return completedWorkout;
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => notifyListeners(),
    );
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _persist() {
    final workout = _activeWorkout;
    final savedWorkout = workout == null ? null : jsonEncode(workout.toJson());
    _persistence = _persistence.then((_) => _saveState(savedWorkout));
    return _persistence;
  }

  Future<void> _saveState(String? savedWorkout) async {
    try {
      await appDatabase.writeValues({_activeWorkoutKey: savedWorkout});
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'workout persistence',
          context: ErrorDescription('while saving the active workout'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}

final workoutSession = WorkoutSession();
