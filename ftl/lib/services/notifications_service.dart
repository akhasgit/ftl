import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/task.dart';

class NotificationsService {
  static const _channelPomodoro = AndroidNotificationChannel(
    'ftl_pomodoro',
    'Pomodoro',
    description: 'Pomodoro session start/end',
    importance: Importance.high,
  );
  static const _channelDeadline = AndroidNotificationChannel(
    'ftl_deadline',
    'Deadlines',
    description: 'Task deadline reminders',
    importance: Importance.high,
  );
  static const _channelAi = AndroidNotificationChannel(
    'ftl_ai',
    'AI updates',
    description: 'AI completion notifications',
    importance: Importance.defaultImportance,
  );

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    // Local timezone — fall back to UTC if platform plugin doesn't expose it.
    try {
      tz.setLocalLocation(tz.getLocation(tz.local.name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(initSettings);

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.createNotificationChannel(_channelPomodoro);
    await androidImpl?.createNotificationChannel(_channelDeadline);
    await androidImpl?.createNotificationChannel(_channelAi);

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  int _pomodoroId(String taskId) {
    return ('pomo:$taskId').hashCode & 0x7fffffff;
  }

  int _deadlineId(String taskId) {
    return ('deadline:$taskId').hashCode & 0x7fffffff;
  }

  Future<void> schedulePomodoroEnd({
    required String taskId,
    required int seconds,
    required bool work,
  }) async {
    final id = _pomodoroId(taskId);
    await _plugin.cancel(id);
    final when = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));
    try {
      await _plugin.zonedSchedule(
        id,
        work ? 'Focus session done' : 'Break over',
        work ? 'Tap to log the session and start a break.' : 'Back to work?',
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'ftl_pomodoro',
            'Pomodoro',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('schedulePomodoroEnd error: $e');
    }
  }

  Future<void> cancelPomodoroFor(String taskId) => _plugin.cancel(_pomodoroId(taskId));

  Future<void> firePomodoroDone(String taskId, {required bool work}) async {
    await _plugin.show(
      _pomodoroId(taskId),
      work ? 'Focus session done' : 'Break over',
      work ? 'Time for a short break.' : 'Back to work?',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'ftl_pomodoro',
          'Pomodoro',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Reconcile scheduled deadline notifications with the current task set.
  /// Caps at 20 nearest within the next 30 days to stay under iOS's 64-pending limit.
  Future<void> syncDeadlineReminders(List<Task> tasks) async {
    final now = tz.TZDateTime.now(tz.local);
    final cutoff = now.add(const Duration(days: 30));
    final candidates = tasks
        .where((t) =>
            t.deadline != null &&
            t.status == TaskStatus.active &&
            t.deadline!.isAfter(now.subtract(const Duration(hours: 1))))
        .toList()
      ..sort((a, b) => a.deadline!.compareTo(b.deadline!));

    final toSchedule = candidates
        .where((t) => t.deadline!.isBefore(cutoff))
        .take(20)
        .toList();

    // Cancel reminders we no longer want.
    final pending = await _plugin.pendingNotificationRequests();
    final wantedIds = toSchedule.map((t) => _deadlineId(t.id)).toSet();
    for (final p in pending) {
      // Only touch our deadline channel notifications (best-effort: we tag by id namespace).
      if (!wantedIds.contains(p.id)) {
        // Skip if this might be a pomodoro id; conservative: only cancel ids we own.
        if (tasks.any((t) => _deadlineId(t.id) == p.id)) {
          await _plugin.cancel(p.id);
        }
      }
    }

    for (final t in toSchedule) {
      final id = _deadlineId(t.id);
      final remindAt = t.deadline!.subtract(const Duration(hours: 1));
      final when = remindAt.isBefore(now.toLocal())
          ? tz.TZDateTime.from(t.deadline!, tz.local)
          : tz.TZDateTime.from(remindAt, tz.local);
      await _plugin.cancel(id);
      try {
        await _plugin.zonedSchedule(
          id,
          'Deadline approaching',
          t.title,
          when,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'ftl_deadline',
              'Deadlines',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('syncDeadlineReminders error: $e');
      }
    }
  }
}

final notificationsServiceProvider = Provider<NotificationsService>(
  (ref) => NotificationsService(),
);
