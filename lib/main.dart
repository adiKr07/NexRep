import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fitmeadi/providers/body_weight_tracker.dart';
import 'package:fitmeadi/providers/workout_provider.dart';
import 'package:fitmeadi/screens/timer_session.dart';
import 'package:fitmeadi/screens/stopwatch_session.dart';
import 'package:fitmeadi/providers/workout_session.dart';
import 'package:fitmeadi/services/timer_notification_service.dart';
import 'screens/main_nav_screen.dart';
import 'screens/workout_screen.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
bool _startupReady = false;
bool _pendingWorkoutOpen = false;

void _openWorkoutFromNotification() {
  if (!_startupReady) {
    _pendingWorkoutOpen = true;
    return;
  }

  _navigateToWorkout();
}

void _navigateToWorkout() {
  final navigator = _navigatorKey.currentState;
  if (navigator == null) return;

  navigator.popUntil((route) => route.isFirst);
  navigator.push(MaterialPageRoute(builder: (_) => const WorkoutScreen()));
}

Future<void> _restoreAppState() async {
  await _initializeNotificationState();
  await timerSession.restore();
  await stopwatchSession.restore();
  await workoutManager.loadWorkouts();
  await bodyWeightTracker.restore();
  await workoutSession.restore();
}

Future<void> _initializeNotificationState() async {
  final notifications = TimerNotificationService.instance;
  try {
    await notifications.initialize(
      onWorkoutNotificationTap: _openWorkoutFromNotification,
    );
    if (await notifications.didLaunchFromWorkoutNotification()) {
      _pendingWorkoutOpen = true;
    }
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'app startup',
        context: ErrorDescription('while initializing workout notifications'),
      ),
    );
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final startup = _restoreAppState();
  unawaited(
    startup.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'app startup',
            context: ErrorDescription('while restoring saved workout state'),
          ),
        );
      },
    ),
  );
  runApp(MyApp(initialization: startup));
  unawaited(_requestNotificationPermission());
}

Future<void> _requestNotificationPermission() async {
  final service = TimerNotificationService.instance;
  try {
    await WidgetsBinding.instance.endOfFrame;
    await service.requestNotificationPermission();
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'app startup',
        context: ErrorDescription('while initializing notifications'),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialization});

  final Future<void>? initialization;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Workout Tracker',
      theme: AppTheme.dark,
      home: initialization == null
          ? const MainNavScreen()
          : _StartupGate(initialization: initialization!),
    );
  }
}

class _StartupGate extends StatelessWidget {
  const _StartupGate({required this.initialization});

  final Future<void> initialization;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _StartupFailureScreen();
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _StartupScreen();
        }

        if (!_startupReady) {
          _startupReady = true;
          if (_pendingWorkoutOpen) {
            _pendingWorkoutOpen = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _navigateToWorkout();
            });
          }
        }
        return const MainNavScreen();
      },
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Restoring your workout...',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _StartupFailureScreen extends StatelessWidget {
  const _StartupFailureScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Unable to restore your saved workout. Please restart the app '
            'and check the debug console if the problem continues.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}
