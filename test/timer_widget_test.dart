import 'package:fitmeadi/screens/timer.dart';
import 'package:fitmeadi/screens/timer_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
    timerSession.isRunning = false;
    timerSession.totalDuration = const Duration(minutes: 1);
    timerSession.remaining = Duration.zero;
  });

  testWidgets('a finished timer can be increased by dragging its digits', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: CircularTimerWidget())),
      ),
    );

    expect(find.text('DRAG TO SET'), findsOneWidget);

    await tester.drag(find.text('00').last, const Offset(0, -20));
    await tester.pump();

    expect(timerSession.totalDuration, const Duration(minutes: 1, seconds: 5));
    expect(timerSession.remaining, const Duration(minutes: 1, seconds: 5));
    expect(find.text('05'), findsOneWidget);
  });
}
