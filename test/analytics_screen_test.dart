import 'package:fitmeadi/models/workout_mod.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/screens/analytics_tab.dart';
import 'package:fitmeadi/screens/exercise_analytics_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
    workoutManager.workouts.clear();
  });

  testWidgets('analytics opens charts with trend and muscle breakdown', (
    tester,
  ) async {
    await workoutManager.addCompletedWorkout(
      Workout(
        date: DateTime.now(),
        exercises: [
          ExerciseEntry(
            exerciseName: 'Flat Barbell Bench Press',
            sets: [WorkoutSet(reps: 8, weight: 50)],
          ),
        ],
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: AnalyticsScreen()));
    expect(find.text('YOUR TRAINING, DECODED'), findsOneWidget);
    expect(find.text('400 kg'), findsNWidgets(2));

    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View charts').first);
    await tester.pumpAndSettle();
    expect(find.text('Volume momentum'), findsOneWidget);

    await tester.tap(find.text('Muscles'));
    await tester.pumpAndSettle();
    expect(find.text('Muscle-group split'), findsOneWidget);
    expect(find.text('Chest'), findsOneWidget);
  });

  testWidgets('analytics progress section follows the stats grid closely', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    await tester.pumpWidget(const MaterialApp(home: AnalyticsScreen()));
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();

    final gridBottom = tester.getBottomLeft(find.byType(GridView).first).dy;
    final sectionTop = tester
        .getTopLeft(find.text('Explore your progress'))
        .dy;

    expect(sectionTop - gridBottom, lessThanOrEqualTo(40));
  });

  testWidgets('exercise analytics starts with the movement GIF', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ExerciseAnalyticsScreen(
          initialExercise: 'Flat Barbell Bench Press',
        ),
      ),
    );

    expect(find.text('MOVEMENT PREVIEW'), findsOneWidget);
    expect(find.text('Flat Barbell Bench Press'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Estimated 1RM'), findsOneWidget);
  });
}
