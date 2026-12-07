import 'package:fitmeadi/data/app_database.dart';
import 'package:fitmeadi/screens/stopwatch_session.dart';
import 'package:fitmeadi/screens/timer_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
  });

  test(
    'restores a timer whose end time passed while the app was closed',
    () async {
      final expiredAt = DateTime.now().subtract(const Duration(seconds: 1));
      await appDatabase.writeValues({
        'timer_total_duration_ms': '60000',
        'timer_remaining_duration_ms': '1000',
        'timer_end_time_ms': '${expiredAt.millisecondsSinceEpoch}',
      });

      final session = TimerSession();
      await session.restore();

      expect(session.isRunning, isFalse);
      expect(session.remaining, Duration.zero);
      expect(session.isFinished, isTrue);
    },
  );

  test('restores the elapsed time of a paused stopwatch', () async {
    await appDatabase.writeInt('stopwatch_elapsed_ms', 12345);

    final session = StopwatchSession();
    await session.restore();

    expect(session.isRunning, isFalse);
    expect(session.elapsed, const Duration(milliseconds: 12345));
  });

  test('does not restore a stopwatch while a timer is active', () async {
    await appDatabase.writeValues({
      'timer_total_duration_ms': '60000',
      'timer_remaining_duration_ms': '30000',
      'stopwatch_elapsed_ms': '12345',
    });

    timerSession.isRunning = false;
    await timerSession.restore();
    await stopwatchSession.restore();

    expect(timerSession.isActive, isTrue);
    expect(stopwatchSession.isActive, isFalse);
  });
}
