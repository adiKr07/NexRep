import 'package:fitmeadi/providers/workout_session.dart';
import 'package:fitmeadi/screens/analytics_tab.dart';
import 'package:fitmeadi/screens/main_nav_screen.dart';
import 'package:fitmeadi/screens/workout_tab.dart';
import 'package:fitmeadi/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
  });

  testWidgets('home shows pinned workout details and opens the session', (
    tester,
  ) async {
    await workoutSession.startWorkout();
    await workoutSession.addExercise('Barbell Squat');
    final exercise = workoutSession.activeWorkout!.exercises.single;
    await workoutSession.addSet(exercise);
    await workoutSession.updateSet(
      exercise,
      exercise.sets.single,
      reps: 8,
      weight: 100,
    );

    await tester.pumpWidget(const MaterialApp(home: MainNavScreen()));
    await tester.pump();

    expect(find.text('WORKOUT IN PROGRESS'), findsOneWidget);
    expect(find.text('800 kg'), findsOneWidget);
    expect(find.textContaining('Good '), findsOneWidget);

    await tester.tap(find.text('WORKOUT IN PROGRESS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Log Workout'), findsOneWidget);

    await workoutSession.finishWorkout();
  });

  testWidgets('analytics app bar uses the dark background', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AnalyticsScreen()));

    final appBar = tester.widget<AppBar>(find.byType(AppBar).first);
    expect(appBar.backgroundColor, AppColors.background);
  });

  testWidgets('workout tab shows history without workout or routine buttons', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WorkoutTab()));

    expect(find.text('Workout history'), findsOneWidget);
    expect(find.text('Start Empty Workout'), findsNothing);
    expect(find.text('New Routine'), findsNothing);
    expect(find.text('Explore Routines'), findsNothing);
  });
}
