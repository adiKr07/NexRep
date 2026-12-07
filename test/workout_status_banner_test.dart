import 'package:fitmeadi/models/workout_mod.dart';
import 'package:fitmeadi/screens/timer_session.dart';
import 'package:fitmeadi/screens/workout_status_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows and opens the active timer from the workout banner', (
    tester,
  ) async {
    var timerOpened = false;
    timerSession.totalDuration = const Duration(minutes: 2);
    timerSession.remaining = const Duration(minutes: 1);
    timerSession.isRunning = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkoutStatusBanner(
            workout: Workout(date: DateTime(2026), exercises: const []),
            elapsed: Duration.zero,
            onTimerTap: () => timerOpened = true,
          ),
        ),
      ),
    );

    expect(find.text('Timer · Paused'), findsOneWidget);
    expect(find.text('01:00'), findsOneWidget);

    await tester.tap(find.text('Timer · Paused'));
    expect(timerOpened, isTrue);

    timerSession.totalDuration = const Duration(seconds: 60);
    timerSession.remaining = const Duration(seconds: 60);
  });
}
