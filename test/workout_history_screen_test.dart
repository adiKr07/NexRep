import 'package:fitmeadi/models/workout_mod.dart';
import 'package:fitmeadi/data/app_database.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/providers/workout_session.dart';
import 'package:fitmeadi/screens/workout_detail_screen.dart';
import 'package:fitmeadi/screens/workout_edit_screen.dart';
import 'package:fitmeadi/screens/workout_tab.dart';
import 'package:fitmeadi/screens/workout_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
    workoutManager.workouts.clear();
  });

  testWidgets('calendar workout card opens its session details', (
    tester,
  ) async {
    final now = DateTime.now();
    await workoutManager.addCompletedWorkout(
      Workout(
        date: now,
        startedAt: now.subtract(const Duration(minutes: 50)),
        endedAt: now,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));
    expect(find.text('Barbell Squat'), findsNothing);
    await tester.tap(find.byType(WorkoutSummaryCard));
    await tester.pumpAndSettle();

    expect(find.byType(WorkoutDetailScreen), findsOneWidget);
    expect(find.text('Barbell Squat'), findsOneWidget);
    expect(find.text('Muscle split'), findsOneWidget);
    expect(find.text('Exercises and sets'), findsOneWidget);
    expect(find.text('400 kg · 100%'), findsOneWidget);
  });

  testWidgets('workout card deletion requires confirmation', (tester) async {
    final now = DateTime.now();
    await workoutManager.addCompletedWorkout(
      Workout(
        date: now,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));
    await tester.tap(find.byTooltip('Delete workout'));
    await tester.pumpAndSettle();

    expect(find.text('Delete entire workout?'), findsOneWidget);
    expect(workoutManager.workouts, hasLength(1));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(workoutManager.workouts, hasLength(1));
    expect(await appDatabase.readWorkoutPayloads(), hasLength(1));
  });

  testWidgets('confirmed workout deletion removes all its saved data', (
    tester,
  ) async {
    final now = DateTime.now();
    await workoutManager.addCompletedWorkout(
      Workout(
        date: now,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));
    await tester.tap(find.byTooltip('Delete workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete workout'));
    await tester.pumpAndSettle();

    expect(workoutManager.workouts, isEmpty);
    expect(await appDatabase.readWorkoutPayloads(), isEmpty);
    expect(find.byType(WorkoutSummaryCard), findsNothing);
  });

  testWidgets('custom calendar highlights muscle groups and selects dates', (
    tester,
  ) async {
    final now = DateTime.now();
    await workoutManager.addCompletedWorkout(
      Workout(
        date: now,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Flat Barbell Bench Press',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
          ExerciseEntry(
            exerciseName: 'Barbell Row',
            sets: [WorkoutSet(reps: 8, weight: 40)],
          ),
        ],
      ),
    );
    final otherDay = DateTime(now.year, now.month, now.day == 1 ? 2 : 1);
    await workoutManager.addCompletedWorkout(
      Workout(
        date: otherDay,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));
    await tester.tap(find.byTooltip('Open workout calendar'));
    await tester.pumpAndSettle();

    expect(find.text('Workout calendar'), findsOneWidget);
    expect(find.byType(CalendarDatePicker), findsNothing);
    expect(find.byTooltip('Chest · Back'), findsOneWidget);
    final selectedChestDot = tester.widget<Container>(
      find.byKey(const ValueKey('calendar-dot-chest')),
    );
    final selectedDotColor =
        (selectedChestDot.decoration! as BoxDecoration).color!;
    expect(selectedDotColor.computeLuminance(), lessThan(0.3));

    final unselectedLegDot = tester.widget<Container>(
      find.byKey(const ValueKey('calendar-dot-legs')),
    );
    final unselectedDotColor =
        (unselectedLegDot.decoration! as BoxDecoration).color!;
    expect(unselectedDotColor.computeLuminance(), greaterThan(0.4));

    await tester.tap(
      find.byKey(ValueKey('calendar-day-${now.year}-${now.month}-${now.day}')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Workout session'), findsOneWidget);
  });

  testWidgets(
    'calendar can log a past workout without interrupting an active session',
    (tester) async {
      if (workoutSession.isActive) {
        await workoutSession.discardWorkout();
      }
      await workoutSession.startWorkout();
      final activeWorkout = workoutSession.activeWorkout;
      final today = DateTime.now();
      final previousDate = DateTime(today.year, today.month, today.day - 1);

      await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));
      await tester.tap(find.byTooltip('Open workout calendar'));
      await tester.pumpAndSettle();

      if (previousDate.month != today.month) {
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.byKey(
          ValueKey(
            'calendar-day-${previousDate.year}-'
            '${previousDate.month}-${previousDate.day}',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Log workout'));
      await tester.pumpAndSettle();

      expect(find.text('Workout in progress'), findsNothing);
      expect(find.text('Log workout'), findsOneWidget);
      expect(workoutSession.isActive, isTrue);
      expect(workoutSession.activeWorkout, same(activeWorkout));

      await tester.tap(find.text('Add exercise'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chest'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNWidgets(5));
      await tester.tap(find.text('Flat Barbell Bench Press'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '50');
      await tester.enterText(find.byType(TextField).last, '8');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final savedWorkout = workoutManager
          .getWorkoutsForDate(previousDate)
          .single;
      expect(savedWorkout.date, DateUtils.dateOnly(previousDate));
      expect(savedWorkout.startedAt, isNull);
      expect(savedWorkout.endedAt, isNull);
      expect(savedWorkout.totalSets, 1);
      expect(workoutSession.isActive, isTrue);
      expect(workoutSession.activeWorkout, same(activeWorkout));
      await workoutSession.discardWorkout();
      await tester.pump();
    },
  );

  testWidgets('future dates keep the calendar open behind an image meme', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));

    final nextWeekButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Next week'),
        matching: find.byType(IconButton),
      ),
    );
    expect(nextWeekButton.onPressed, isNull);

    final today = DateTime.now();
    final futureDate = DateTime(today.year, today.month, today.day + 1);
    await tester.tap(find.byTooltip('Open workout calendar'));
    await tester.pumpAndSettle();
    if (futureDate.month != today.month) {
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(
      find.byKey(
        ValueKey(
          'calendar-day-${futureDate.year}-${futureDate.month}-${futureDate.day}',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey('meme-overlay-image')), findsOneWidget);
    expect(find.text('Time traveler?'), findsNothing);
    expect(find.text('Workout calendar'), findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('meme-overlay-image')), findsNothing);
    expect(find.text('Workout calendar'), findsOneWidget);
    expect(find.text('Workout session'), findsNothing);
  });

  testWidgets('manual workout times can cross midnight after the start date', (
    tester,
  ) async {
    final workoutDate = DateTime(2026, 12, 4);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(alwaysUse24HourFormat: false),
          child: WorkoutEditScreen(
            workout: Workout(
              date: workoutDate,
              exercises: [
                ExerciseEntry(
                  exerciseName: 'Barbell Squat',
                  sets: [WorkoutSet(reps: 8, weight: 50)],
                ),
              ],
            ),
            isNewWorkout: true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add workout time'));
    await tester.pumpAndSettle();

    Future<void> chooseTime(
      String button,
      String hour,
      String minute,
      String period,
    ) async {
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to text input mode'));
      await tester.pumpAndSettle();
      final timeFields = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(timeFields.first, hour);
      await tester.enterText(timeFields.last, minute);
      await tester.tap(
        find.descendant(
          of: find.byType(TimePickerDialog),
          matching: find.text(period),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(TimePickerDialog),
          matching: find.text('OK'),
        ),
      );
      await tester.pumpAndSettle();
    }

    await chooseTime('Start time', '11', '30', 'PM');
    await chooseTime('End time', '1', '15', 'AM');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final savedWorkout = workoutManager.workouts.single;
    expect(savedWorkout.date, workoutDate);
    expect(savedWorkout.startedAt, DateTime(2026, 12, 4, 23, 30));
    expect(savedWorkout.endedAt, DateTime(2026, 12, 5, 1, 15));
  });

  testWidgets('workout tab scrolls without overflow on a compact screen', (
    tester,
  ) async {
    final view = tester.view;
    final originalSize = view.physicalSize;
    final originalPixelRatio = view.devicePixelRatio;
    view.physicalSize = const Size(320, 360);
    view.devicePixelRatio = 1;
    addTearDown(() {
      view.physicalSize = originalSize;
      view.devicePixelRatio = originalPixelRatio;
    });

    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('No workouts logged on this day'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('completed workout edits save set values and removals', (
    tester,
  ) async {
    final now = DateTime.now();
    await workoutManager.addCompletedWorkout(
      Workout(
        date: now,
        startedAt: now.subtract(const Duration(minutes: 50)),
        endedAt: now,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [
              WorkoutSet(reps: 8, weight: 50),
              WorkoutSet(reps: 6, weight: 55),
            ],
          ),
          ExerciseEntry(
            exerciseName: 'Flat Barbell Bench Press',
            sets: [WorkoutSet(reps: 10, weight: 40)],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutDetailScreen(workout: workoutManager.workouts.single),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove set').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '60');
    await tester.enterText(find.byType(TextField).at(1), '10');
    await tester.pump();

    await tester.ensureVisible(find.byTooltip('Remove exercise').last);
    await tester.tap(find.byTooltip('Remove exercise').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final savedWorkout = workoutManager.workouts.single;
    expect(savedWorkout.exercises, hasLength(1));
    expect(savedWorkout.exercises.single.exerciseName, 'Barbell Squat');
    expect(savedWorkout.exercises.single.sets, hasLength(1));
    expect(savedWorkout.exercises.single.sets.single.weight, 60);
    expect(savedWorkout.exercises.single.sets.single.reps, 10);
    expect(find.text('600 kg · 100%'), findsOneWidget);
  });

  testWidgets('historical workout picker adds a selected exercise', (
    tester,
  ) async {
    final now = DateTime.now();
    await workoutManager.addCompletedWorkout(
      Workout(
        date: now,
        exercises: [
          ExerciseEntry(
            exerciseName: 'Barbell Squat',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: WorkoutDetailScreen(workout: workoutManager.workouts.single),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add exercise'));
    await tester.pumpAndSettle();
    expect(find.text('Choose an exercise'), findsOneWidget);

    await tester.tap(find.text('Chest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Incline Barbell Bench Press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      workoutManager.workouts.single.exercises.map(
        (exercise) => exercise.exerciseName,
      ),
      contains('Incline Barbell Bench Press'),
    );
  });
}
