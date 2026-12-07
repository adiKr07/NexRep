import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../services/timer_notification_service.dart';
import 'stopwatch_session.dart';

class TimerSession extends ChangeNotifier {
  static const String _totalDurationKey = 'timer_total_duration_ms';
  static const String _remainingDurationKey = 'timer_remaining_duration_ms';
  static const String _endTimeKey = 'timer_end_time_ms';

  Duration totalDuration = const Duration(seconds: 60);
  Duration remaining = const Duration(seconds: 60);
  bool isRunning = false;

  Timer? _ticker;
  DateTime? _endTime;
  Future<void> _persistence = Future<void>.value();

  bool get isActive =>
      remaining < totalDuration && remaining > Duration.zero || isRunning;

  bool get isFinished =>
      remaining == Duration.zero && totalDuration > Duration.zero;

  Future<void> restore() async {
    totalDuration = Duration(
      milliseconds:
          await appDatabase.readInt(_totalDurationKey) ??
          totalDuration.inMilliseconds,
    );

    final endTimeMilliseconds = await appDatabase.readInt(_endTimeKey);
    if (endTimeMilliseconds != null) {
      _endTime = DateTime.fromMillisecondsSinceEpoch(endTimeMilliseconds);
      remaining = _endTime!.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        remaining = Duration.zero;
        _endTime = null;
        await _persist();
      } else {
        isRunning = true;
        unawaited(TimerNotificationService.instance.setTimerEnd(_endTime));
        _startTicker();
      }
    } else {
      remaining = Duration(
        milliseconds:
            await appDatabase.readInt(_remainingDurationKey) ??
            totalDuration.inMilliseconds,
      );
    }

    notifyListeners();
  }

  void setDuration(Duration newDuration) {
    if (isRunning) return;
    totalDuration = newDuration;
    remaining = newDuration;
    unawaited(_persist());
    notifyListeners();
  }

  void start() {
    stopwatchSession.reset();
    if (isRunning || remaining <= Duration.zero) return;
    isRunning = true;
    _endTime = DateTime.now().add(remaining);
    unawaited(_persist());
    unawaited(TimerNotificationService.instance.setTimerEnd(_endTime));

    _startTicker();
    notifyListeners();
  }

  void _startTicker() {
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final diff = _endTime!.difference(DateTime.now());
      if (diff <= Duration.zero) {
        remaining = Duration.zero;
        _stopTicker();
        isRunning = false;
        _endTime = null;
        unawaited(_persist());
        notifyListeners();
      } else {
        remaining = diff;
        notifyListeners();
      }
    });
  }

  void pause() {
    if (!isRunning) return;
    remaining = _endTime!.difference(DateTime.now());
    if (remaining <= Duration.zero) remaining = Duration.zero;
    _stopTicker();
    isRunning = false;
    _endTime = null;
    unawaited(_persist());
    unawaited(TimerNotificationService.instance.setTimerEnd(null));
    notifyListeners();
  }

  void reset() {
    _stopTicker();
    isRunning = false;
    _endTime = null;
    remaining = totalDuration;
    unawaited(_persist());
    unawaited(TimerNotificationService.instance.setTimerEnd(null));
    notifyListeners();
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _persist() {
    final totalMilliseconds = totalDuration.inMilliseconds;
    final remainingMilliseconds = remaining.inMilliseconds;
    final endTimeMilliseconds = _endTime?.millisecondsSinceEpoch;
    _persistence = _persistence.then(
      (_) => _saveState(
        totalMilliseconds,
        remainingMilliseconds,
        endTimeMilliseconds,
      ),
    );
    return _persistence;
  }

  Future<void> _saveState(
    int totalMilliseconds,
    int remainingMilliseconds,
    int? endTimeMilliseconds,
  ) async {
    try {
      await appDatabase.writeValues({
        _totalDurationKey: totalMilliseconds.toString(),
        _remainingDurationKey: remainingMilliseconds.toString(),
        _endTimeKey: endTimeMilliseconds?.toString(),
      });
    } catch (error, stackTrace) {
      _reportPersistenceError(error, stackTrace);
    }
  }

  void _reportPersistenceError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'timer persistence',
        context: ErrorDescription('while saving timer state'),
      ),
    );
  }
}

final timerSession = TimerSession();
