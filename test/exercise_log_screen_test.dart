import 'package:fitmeadi/exerciselist.dart';
import 'package:fitmeadi/models/workout_mod.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/screens/exercise_log_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
    workoutManager.workouts.clear();
  });

  testWidgets('set action sheet edits or deletes the selected set', (
    tester,
  ) async {
    final entry = ExerciseEntry(
      exerciseName: 'Flat Barbell Bench Press',
      sets: [WorkoutSet(reps: 8, weight: 40)],
    );
    await workoutManager.addCompletedWorkout(
      Workout(date: DateTime.now(), exercises: [entry]),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ExerciseLogScreen(
          exercise: const Exerciselist(
            label: 'Flat Barbell Bench Press',
            imagePath: 'assets/images/Barbell-Bench-Press_Chest.gif',
          ),
          existingEntry: entry,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Set actions'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Delete')).style?.color,
      Colors.redAccent,
    );

    await tester.tap(find.text('Edit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Set Details'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(entry.sets.single.reps, 8);

    await tester.tap(find.byTooltip('Set actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(entry.sets, isEmpty);
    expect(find.text('Add Set'), findsOneWidget);
  });
}
