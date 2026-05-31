class PriorityWeights {
  final double deadline;
  final double importance;
  final double duration;
  const PriorityWeights({
    this.deadline = 0.5,
    this.importance = 0.35,
    this.duration = 0.15,
  });

  Map<String, dynamic> toMap() => {
        'deadline': deadline,
        'importance': importance,
        'duration': duration,
      };

  factory PriorityWeights.fromMap(Map<String, dynamic>? m) => PriorityWeights(
        deadline: ((m?['deadline'] ?? 0.5) as num).toDouble(),
        importance: ((m?['importance'] ?? 0.35) as num).toDouble(),
        duration: ((m?['duration'] ?? 0.15) as num).toDouble(),
      );
}

class NotificationPrefs {
  final bool deadlineReminders;
  final bool aiDone;
  final bool dailySummary;
  const NotificationPrefs({
    this.deadlineReminders = true,
    this.aiDone = true,
    this.dailySummary = false,
  });

  Map<String, dynamic> toMap() => {
        'deadlineReminders': deadlineReminders,
        'aiDone': aiDone,
        'dailySummary': dailySummary,
      };

  factory NotificationPrefs.fromMap(Map<String, dynamic>? m) => NotificationPrefs(
        deadlineReminders: (m?['deadlineReminders'] ?? true) as bool,
        aiDone: (m?['aiDone'] ?? true) as bool,
        dailySummary: (m?['dailySummary'] ?? false) as bool,
      );
}

class UserSettings {
  final int pomodoroWorkMin;
  final int pomodoroBreakMin;
  final PriorityWeights priorityWeights;
  final NotificationPrefs notifications;

  const UserSettings({
    this.pomodoroWorkMin = 25,
    this.pomodoroBreakMin = 5,
    this.priorityWeights = const PriorityWeights(),
    this.notifications = const NotificationPrefs(),
  });

  Map<String, dynamic> toMap() => {
        'pomodoroWorkMin': pomodoroWorkMin,
        'pomodoroBreakMin': pomodoroBreakMin,
        'priorityWeights': priorityWeights.toMap(),
        'notifications': notifications.toMap(),
      };

  factory UserSettings.fromMap(Map<String, dynamic>? m) => UserSettings(
        pomodoroWorkMin: (m?['pomodoroWorkMin'] ?? 25) as int,
        pomodoroBreakMin: (m?['pomodoroBreakMin'] ?? 5) as int,
        priorityWeights: PriorityWeights.fromMap(
          (m?['priorityWeights'] as Map?)?.cast<String, dynamic>(),
        ),
        notifications: NotificationPrefs.fromMap(
          (m?['notifications'] as Map?)?.cast<String, dynamic>(),
        ),
      );
}
