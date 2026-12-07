import 'package:fitmeadi/providers/workout_session.dart';
import 'package:fitmeadi/models/workout_mod.dart';
import 'package:fitmeadi/screens/workout_screen.dart';
import 'package:fitmeadi/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

Future<void> _pumpUiTransitions(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(() async {
    await resetTestDatabase();
  });

  testWidgets('starts a workout and adds exercises with editable sets', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WorkoutScreen()));
    await tester.pump();

    expect(workoutSession.isActive, isTrue);
    expect(find.text('Add exercise'), findsOneWidget);

    await tester.tap(find.text('Add exercise'));
    await _pumpUiTransitions(tester);
    await tester.tap(find.text('Chest').last);
    await _pumpUiTransitions(tester);
    expect(find.byType(Image), findsNWidgets(5));
    await tester.tap(find.text('Flat Barbell Bench Press'));
    await _pumpUiTransitions(tester);

    expect(find.text('Flat Barbell Bench Press'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.text('Add exercise'));
    await _pumpUiTransitions(tester);
    await tester.tap(find.byTooltip('Search exercises'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).first, 'lat pulldown');
    await tester.pump();
    expect(find.text('Lat Pulldown'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
    await tester.tap(find.text('Lat Pulldown'));
    await _pumpUiTransitions(tester);
    expect(
      workoutSession.activeWorkout!.exercises.map(
        (exercise) => exercise.exerciseName,
      ),
      containsAll(['Flat Barbell Bench Press', 'Lat Pulldown']),
    );

    await tester.tap(find.text('Add set').first);
    await tester.pump();
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).first, '125');
    await tester.enterText(find.byType(TextField).last, '8');
    await tester.pump();

    final benchPress = workoutSession.activeWorkout!.exercises.first;
    expect(benchPress.sets.first.weight, 125);
    expect(benchPress.sets.first.reps, 8);

    await tester.tap(find.byTooltip('Set 1 type: Normal Set'));
    await _pumpUiTransitions(tester);
    expect(find.text('Select Set Type'), findsOneWidget);
    await tester.tap(find.text('Warm Up Set'));
    await _pumpUiTransitions(tester);
    expect(benchPress.sets.first.type, WorkoutSetType.warmUp);
    expect(find.byTooltip('Set 1 type: Warm Up Set'), findsOneWidget);

    await tester.tap(find.byTooltip('Set 1 type: Warm Up Set'));
    await _pumpUiTransitions(tester);
    await tester.tap(find.text('Failure Set'));
    await _pumpUiTransitions(tester);
    final failureMarker = tester.widget<Text>(
      find.descendant(
        of: find.byTooltip('Set 1 type: Failure Set'),
        matching: find.text('F'),
      ),
    );
    expect(failureMarker.style?.color, const Color(0xFFFF5A5F));

    await tester.tap(find.byTooltip('Set 1 type: Failure Set'));
    await _pumpUiTransitions(tester);
    await tester.tap(find.text('Warm Up Set'));
    await _pumpUiTransitions(tester);

    await tester.tap(find.byTooltip('Mark set done').first);
    await _pumpUiTransitions(tester);
    expect(benchPress.sets.first.isCompleted, isTrue);
    expect(find.byKey(const ValueKey('meme-overlay-image')), findsOneWidget);
    expect(find.text('Set demolished!'), findsNothing);
    final completedWarmupMarker = tester.widget<Text>(
      find.descendant(
        of: find.byTooltip('Set 1 type: Warm Up Set'),
        matching: find.text('W'),
      ),
    );
    expect(completedWarmupMarker.style?.color, AppColors.neonOrange);
    await tester.tapAt(const Offset(4, 4));
    await _pumpUiTransitions(tester);
    expect(find.byKey(const ValueKey('meme-overlay-image')), findsNothing);

    await tester.tap(find.text('Finish'));
    await _pumpUiTransitions(tester);
    expect(find.text('Keep working out'), findsOneWidget);
    await tester.tap(find.text('Keep working out'));
    await _pumpUiTransitions(tester);
    expect(workoutSession.isActive, isTrue);

    await tester.tap(find.text('Finish'));
    await _pumpUiTransitions(tester);
    await tester.tap(find.text('Finish workout'));
    await _pumpUiTransitions(tester);
    expect(workoutSession.isActive, isFalse);
  });

  testWidgets('timer and stopwatch are available from the workout clock menu', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WorkoutScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Timer and stopwatch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Timer'), findsOneWidget);
    expect(find.text('Stopwatch'), findsOneWidget);

    await tester.tap(find.text('Timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Timer'), findsOneWidget);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Timer and stopwatch'), findsOneWidget);
    await workoutSession.discardWorkout();
    await tester.pump();
  });
}
