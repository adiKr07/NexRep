import 'dart:convert';

import 'package:fitmeadi/models/workout_mod.dart';
import 'package:fitmeadi/data/app_database.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/providers/workout_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
  });

  test('active workout resumes and saves a completed session', () async {
    final manager = WorkoutManager();
    final session = WorkoutSession(manager: manager);
    final resumedSession = WorkoutSession(manager: manager);
    addTearDown(session.dispose);
    addTearDown(resumedSession.dispose);

    await session.startWorkout();
    final startedAt = session.startedAt;
    final workoutDate = session.activeWorkout!.date;
    expect(startedAt, isNotNull);
    expect(session.isActive, isTrue);
    expect(await session.addExercise('Barbell Squat'), isTrue);
    expect(await session.addExercise('Barbell Squat'), isFalse);

    final exercise = session.activeWorkout!.exercises.single;
    await session.addSet(exercise);
    final set = exercise.sets.single;
    await session.updateSet(exercise, set, reps: 10, weight: 40);
    await session.updateSetType(exercise, set, WorkoutSetType.failure);
    await session.toggleSetCompletion(exercise, set);

    final savedActiveWorkout = (await appDatabase.readValue('active_workout'))!;
    final activeJson =
        jsonDecode(savedActiveWorkout) as Map<String, dynamic>;
    expect(Workout.fromJson(activeJson).totalVolume, 400);
    expect(
      Workout.fromJson(activeJson).exercises.single.sets.single.isCompleted,
      isTrue,
    );
    expect(
      Workout.fromJson(activeJson).exercises.single.sets.single.type,
      WorkoutSetType.failure,
    );

    await resumedSession.restore();
    expect(resumedSession.isActive, isTrue);
    expect(resumedSession.activeWorkout!.totalVolume, 400);
    expect(
      resumedSession.activeWorkout!.exercises.single.sets.single.isCompleted,
      isTrue,
    );
    expect(
      resumedSession.activeWorkout!.exercises.single.sets.single.type,
      WorkoutSetType.failure,
    );

    final completedWorkout = await resumedSession.finishWorkout();
    expect(completedWorkout, isNotNull);
    expect(completedWorkout!.startedAt, startedAt);
    expect(completedWorkout.date, workoutDate);
    expect(completedWorkout.endedAt, isNotNull);
    expect(completedWorkout.totalSets, 1);
    expect(completedWorkout.totalVolume, 400);
    expect(manager.workouts, hasLength(1));
    expect(resumedSession.isActive, isFalse);
    expect(await appDatabase.readValue('active_workout'), isNull);
  });

  test('older saved workouts without session times still load', () {
    final workout = Workout.fromJson({
      'date': DateTime(2026, 12, 4).toIso8601String(),
      'exercises': [
        {
          'exerciseName': 'Bench Press',
          'sets': [
            {'reps': 8, 'weight': 50},
          ],
        },
      ],
    });

    expect(workout.startedAt, isNull);
    expect(workout.endedAt, isNull);
    expect(workout.totalVolume, 400);
    expect(
      workout.exercises.single.sets.single.type,
      WorkoutSetType.normal,
    );
  });

  test('muscle contribution is calculated for one workout', () {
    final manager = WorkoutManager();
    final workout = Workout(
      date: DateTime(2026, 12, 4),
      exercises: [
        ExerciseEntry(
          exerciseName: 'Barbell Squat',
          sets: [WorkoutSet(reps: 8, weight: 50)],
        ),
        ExerciseEntry(
          exerciseName: 'Flat Barbell Bench Press',
          sets: [WorkoutSet(reps: 10, weight: 40)],
        ),
      ],
    );

    final volumes = manager.getWorkoutMuscleVolumes(workout);
    expect(volumes.values.toList(), [400, 400]);
    expect(manager.getWorkoutMuscleSetCounts(workout).values.toList(), [1, 1]);
  });

  test(
    'editing a completed workout persists only its own updated values',
    () async {
      final manager = WorkoutManager();
      final startedAt = DateTime(2026, 12, 4, 9);
      final original = Workout(
        date: startedAt,
        startedAt: startedAt,
        endedAt: startedAt.add(const Duration(minutes: 45)),
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      );
      final otherWorkout = Workout(
        date: DateTime(2026, 12, 5),
        exercises: [
          ExerciseEntry(
            exerciseName: 'Flat Barbell Bench Press',
            sets: [WorkoutSet(reps: 10, weight: 40)],
          ),
        ],
      );
      await manager.addCompletedWorkout(original);
      await manager.addCompletedWorkout(otherWorkout);

      final edited = Workout(
        date: original.date,
        startedAt: original.startedAt,
        endedAt: original.endedAt,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 10, weight: 55)],
          ),
        ],
      );
      await manager.updateWorkout(original, edited);

      final restoredManager = WorkoutManager();
      await restoredManager.loadWorkouts();
      final restoredWorkouts = restoredManager.workouts;
      expect(restoredWorkouts, hasLength(2));
      expect(restoredWorkouts.first.totalVolume, 550);
      expect(restoredWorkouts.first.startedAt, startedAt);
      expect(
        restoredWorkouts.first.endedAt,
        startedAt.add(const Duration(minutes: 45)),
      );
      expect(restoredWorkouts.last.totalVolume, 400);
    },
  );
}
