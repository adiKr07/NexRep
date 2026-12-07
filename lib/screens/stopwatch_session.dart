import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../services/timer_notification_service.dart';
import 'timer_session.dart';

class StopwatchSession extends ChangeNotifier {
  static const String _elapsedKey = 'stopwatch_elapsed_ms';
  static const String _startedAtKey = 'stopwatch_started_at_ms';

  Duration _elapsedBeforeCurrentRun = Duration.zero;
  DateTime? _runningSince;
  Timer? _ticker;
  Future<void> _persistence = Future<void>.value();

  bool get isRunning => _runningSince != null;

  Duration get elapsed {
    final runningSince = _runningSince;
    if (runningSince == null) return _elapsedBeforeCurrentRun;
    final currentRun = DateTime.now().difference(runningSince);
    return _elapsedBeforeCurrentRun +
        (currentRun.isNegative ? Duration.zero : currentRun);
  }

  bool get isActive => isRunning || elapsed > Duration.zero;

  Future<void> restore() async {
    if (timerSession.isActive) {
      _elapsedBeforeCurrentRun = Duration.zero;
      _runningSince = null;
      await appDatabase.writeValues({
        _elapsedKey: null,
        _startedAtKey: null,
      });
      notifyListeners();
      return;
    }

    _elapsedBeforeCurrentRun = Duration(
      milliseconds: await appDatabase.readInt(_elapsedKey) ?? 0,
    );

    final startedAtMilliseconds = await appDatabase.readInt(_startedAtKey);
    if (startedAtMilliseconds != null) {
      _runningSince = DateTime.fromMillisecondsSinceEpoch(
        startedAtMilliseconds,
      );
      _ticker = Timer.periodic(
        const Duration(milliseconds: 30),
        (_) => notifyListeners(),
      );
      unawaited(
        TimerNotificationService.instance.startStopwatch(_chronometerStart),
      );
    }

    notifyListeners();
  }

  void start() {
    if (isRunning) return;
    timerSession.reset();
    _runningSince = DateTime.now();
    _ticker = Timer.periodic(
      const Duration(milliseconds: 30),
      (_) => notifyListeners(),
    );
    unawaited(_persist());
    unawaited(
      TimerNotificationService.instance.startStopwatch(_chronometerStart),
    );
    notifyListeners();
  }

  void pause() {
    final runningSince = _runningSince;
    if (runningSince == null) return;
    _elapsedBeforeCurrentRun = elapsed;
    _runningSince = null;
    _ticker?.cancel();
    _ticker = null;
    unawaited(_persist());
    unawaited(TimerNotificationService.instance.stopStopwatch());
    notifyListeners();
  }

  void reset() {
    _elapsedBeforeCurrentRun = Duration.zero;
    _runningSince = null;
    _ticker?.cancel();
    _ticker = null;
    unawaited(_persist());
    unawaited(TimerNotificationService.instance.stopStopwatch());
    notifyListeners();
  }

  DateTime get _chronometerStart =>
      (_runningSince ?? DateTime.now()).subtract(_elapsedBeforeCurrentRun);

  Future<void> _persist() {
    final elapsedMilliseconds = _elapsedBeforeCurrentRun.inMilliseconds;
    final startedAtMilliseconds = _runningSince?.millisecondsSinceEpoch;
    _persistence = _persistence.then(
      (_) => _saveState(elapsedMilliseconds, startedAtMilliseconds),
    );
    return _persistence;
  }

  Future<void> _saveState(
    int elapsedMilliseconds,
    int? startedAtMilliseconds,
  ) async {
    try {
      await appDatabase.writeValues({
        _elapsedKey: elapsedMilliseconds.toString(),
        _startedAtKey: startedAtMilliseconds?.toString(),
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
        library: 'stopwatch persistence',
        context: ErrorDescription('while saving stopwatch state'),
      ),
    );
  }
}

final stopwatchSession = StopwatchSession();
