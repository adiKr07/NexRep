import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:live_activities/live_activities.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class TimerNotificationService {
  TimerNotificationService._();

  static final TimerNotificationService instance = TimerNotificationService._();

  static const int _timerNotificationId = 4101;
  static const int _stopwatchNotificationId = 4102;
  static const int _workoutNotificationId = 4103;
  static const int _legacySharedActivityNotificationId = 4102;
  static const String _timerActivityId = 'timer';
  static const String _stopwatchActivityId = 'stopwatch';
  static const String _workoutActivityId = 'workout';
  static const String _appGroupId = 'group.com.example.fitmeadi';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final LiveActivities _liveActivities = LiveActivities();
  DateTime? _requestedTimerEnd;
  Future<void> _timerOperations = Future<void>.value();
  Future<void> _activityOperations = Future<void>.value();
  VoidCallback? _onWorkoutNotificationTap;
  Future<void>? _initialization;

  Future<void> initialize({VoidCallback? onWorkoutNotificationTap}) {
    _onWorkoutNotificationTap = onWorkoutNotificationTap;
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    timezone_data.initializeTimeZones();

    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == 'workout') {
          _onWorkoutNotificationTap?.call();
        }
      },
    );

    if (Platform.isAndroid) {
      await _androidNotifications.stopForegroundService();
      await _notifications.cancel(id: _legacySharedActivityNotificationId);
    } else if (Platform.isIOS) {
      await _liveActivities.init(appGroupId: _appGroupId);
    }
  }

  Future<void> requestNotificationPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _requireInitialized();
      await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  Future<bool> didLaunchFromWorkoutNotification() async {
    await _requireInitialized();
    final launchDetails = await _notifications
        .getNotificationAppLaunchDetails();
    return launchDetails?.didNotificationLaunchApp == true &&
        launchDetails?.notificationResponse?.payload == 'workout';
  }

  Future<void> setTimerEnd(DateTime? endTime) {
    _requestedTimerEnd = endTime;
    _timerOperations = _timerOperations.then((_) async {
      try {
        await _requireInitialized();
        final requestedEnd = _requestedTimerEnd;
        if (requestedEnd == null) {
          await _notifications.cancel(id: _timerNotificationId);
          if (Platform.isIOS) {
            await _liveActivities.endActivity(_timerActivityId);
          }
          return;
        }

        if (Platform.isAndroid) {
          await _showTimerStatus(requestedEnd);
        } else if (Platform.isIOS) {
          await _showTimerLiveActivity(requestedEnd);
        }
        await _scheduleTimerEnd(requestedEnd);
      } catch (error, stackTrace) {
        _reportError(error, stackTrace);
      }
    });
    return _timerOperations;
  }

  Future<void> startStopwatch(DateTime startTime) {
    return _queueActivityUpdate(
      () => _showActivity(
        notificationId: _stopwatchNotificationId,
        activityId: _stopwatchActivityId,
        startTime: startTime,
        title: 'Stopwatch running',
        body: 'Workout time',
        channelId: 'stopwatch_status_v2',
        channelName: 'Stopwatch status',
        payload: 'stopwatch',
      ),
    );
  }

  Future<void> startWorkout(DateTime startTime) {
    return _queueActivityUpdate(
      () => _showActivity(
        notificationId: _workoutNotificationId,
        activityId: _workoutActivityId,
        startTime: startTime,
        title: 'Workout in progress',
        body: 'Tap to return to your workout',
        channelId: 'workout_status_v2',
        channelName: 'Workout status',
        payload: 'workout',
      ),
    );
  }

  Future<void> stopStopwatch() {
    return _queueActivityUpdate(
      () => _endActivity(
        notificationId: _stopwatchNotificationId,
        activityId: _stopwatchActivityId,
      ),
    );
  }

  Future<void> stopWorkout() {
    return _queueActivityUpdate(() async {
      if (Platform.isAndroid) {
        await _androidNotifications.stopForegroundService();
        await _notifications.cancel(id: _workoutNotificationId);
      } else if (Platform.isIOS) {
        await _liveActivities.endActivity(_workoutActivityId);
      }
    });
  }

  Future<void> _queueActivityUpdate(Future<void> Function() operation) {
    _activityOperations = _activityOperations.then((_) async {
      try {
        await _requireInitialized();
        await operation();
      } catch (error, stackTrace) {
        _reportError(error, stackTrace);
      }
    });
    return _activityOperations;
  }

  Future<void> _requireInitialized() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return Future<void>.value();
    }

    final initialization = _initialization;
    if (initialization == null) {
      return Future<void>.error(
        StateError('Timer notifications have not been initialized.'),
      );
    }
    return initialization;
  }

  Future<void> _showActivity({
    required int notificationId,
    required String activityId,
    required DateTime startTime,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String payload,
  }) async {
    if (Platform.isAndroid) {
      final details = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Ongoing workout timing status',
        icon: 'ic_notification',
        importance: Importance.low,
        priority: Priority.low,
        category: notificationId == _workoutNotificationId
            ? AndroidNotificationCategory.service
            : AndroidNotificationCategory.stopwatch,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showWhen: true,
        when: startTime.millisecondsSinceEpoch,
        usesChronometer: true,
        playSound: false,
        enableVibration: false,
        channelShowBadge: false,
      );
      if (notificationId == _workoutNotificationId) {
        await _androidNotifications.startForegroundService(
          id: notificationId,
          title: title,
          body: body,
          notificationDetails: details,
          payload: payload,
          foregroundServiceTypes: const {
            AndroidServiceForegroundType.foregroundServiceTypeSpecialUse,
          },
        );
      } else {
        await _notifications.show(
          id: notificationId,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(android: details),
          payload: payload,
        );
      }
    } else if (Platform.isIOS) {
      await _showLiveActivity(activityId, title: title, startTime: startTime);
    }
  }

  Future<void> _showTimerStatus(DateTime endTime) async {
    await _notifications.show(
      id: _timerNotificationId,
      title: 'Timer running',
      body: 'Time remaining',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'timer_status_v2',
          'Timer status',
          channelDescription: 'Shows the remaining workout timer duration',
          icon: 'ic_notification',
          importance: Importance.low,
          priority: Priority.low,
          category: AndroidNotificationCategory.stopwatch,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          showWhen: true,
          when: endTime.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          playSound: false,
          enableVibration: false,
          channelShowBadge: false,
        ),
      ),
      payload: 'timer',
    );
  }

  Future<void> _showLiveActivity(
    String activityId, {
    required String title,
    required DateTime startTime,
  }) {
    return _liveActivities.createOrUpdateActivity(
      activityId,
      <String, dynamic>{
        'title': title,
        'startTime': startTime.toIso8601String(),
      },
      removeWhenAppIsKilled: false,
      iOSEnableRemoteUpdates: false,
    );
  }

  Future<void> _showTimerLiveActivity(DateTime endTime) {
    return _liveActivities.createOrUpdateActivity(
      _timerActivityId,
      <String, dynamic>{'title': 'Timer', 'endTime': endTime.toIso8601String()},
      removeWhenAppIsKilled: false,
      iOSEnableRemoteUpdates: false,
    );
  }

  Future<void> _endActivity({
    required int notificationId,
    required String activityId,
  }) async {
    if (Platform.isAndroid) {
      await _notifications.cancel(id: notificationId);
    } else if (Platform.isIOS) {
      await _liveActivities.endActivity(activityId);
    }
  }

  Future<void> _scheduleTimerEnd(DateTime endTime) async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final canScheduleExact = await android?.canScheduleExactNotifications();
    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (canScheduleExact == true) {
      scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
    }
    if (canScheduleExact == false) {
      final granted = await android?.requestExactAlarmsPermission();
      if (granted == true) {
        scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
      } else {
        _reportError(
          StateError(
            'Exact alarm access was not granted. The timer alert may be delayed.',
          ),
          StackTrace.current,
        );
      }
    }

    await _notifications.zonedSchedule(
      id: _timerNotificationId,
      title: 'Timer complete',
      body: 'Your timer has finished.',
      scheduledDate: timezone.TZDateTime.from(endTime.toUtc(), timezone.UTC),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'timer_completion_v3',
          'Timer completion',
          channelDescription: 'A single silent vibration when a timer ends',
          icon: 'ic_notification',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          playSound: false,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 250]),
          channelShowBadge: false,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: false,
          presentBadge: false,
        ),
      ),
      androidScheduleMode: scheduleMode,
      payload: 'timer_complete',
    );
  }

  AndroidFlutterLocalNotificationsPlugin get _androidNotifications {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      throw StateError('Android notifications are unavailable.');
    }
    return android;
  }

  void _reportError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'timer notifications',
        context: ErrorDescription('while updating timer notifications'),
      ),
    );
  }
}
