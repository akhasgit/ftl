import 'package:cloud_firestore/cloud_firestore.dart';
import 'plan_step.dart';

enum TaskTier { top5, backlog }

enum TaskStatus { active, archived }

enum AiState { none, planning, planned, executing, executed, error }

class TaskPomodoro {
  final int sessionsCompleted;
  final int totalFocusSeconds;
  const TaskPomodoro({this.sessionsCompleted = 0, this.totalFocusSeconds = 0});

  Map<String, dynamic> toMap() => {
        'sessionsCompleted': sessionsCompleted,
        'totalFocusSeconds': totalFocusSeconds,
      };

  factory TaskPomodoro.fromMap(Map<String, dynamic>? m) => TaskPomodoro(
        sessionsCompleted: (m?['sessionsCompleted'] ?? 0) as int,
        totalFocusSeconds: (m?['totalFocusSeconds'] ?? 0) as int,
      );
}

class Task {
  final String id;
  final String title;
  final String? description;
  final DateTime? deadline;
  final int importance; // 1..3
  final int estimatedMinutes;
  final double priorityScore;
  final TaskTier tier;
  final TaskStatus status;
  final bool isComplex;
  final List<PlanStep> plan;
  final String? aiOutput;
  final AiState aiState;
  final TaskPomodoro pomodoro;
  final String source; // "user" or "hermes"
  final Map<String, int> notifIds;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final DateTime? archivedAt;

  const Task({
    required this.id,
    required this.title,
    this.description,
    this.deadline,
    this.importance = 2,
    this.estimatedMinutes = 30,
    this.priorityScore = 0,
    this.tier = TaskTier.backlog,
    this.status = TaskStatus.active,
    this.isComplex = false,
    this.plan = const [],
    this.aiOutput,
    this.aiState = AiState.none,
    this.pomodoro = const TaskPomodoro(),
    this.source = 'user',
    this.notifIds = const {},
    required this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.archivedAt,
  });

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? deadline,
    bool clearDeadline = false,
    int? importance,
    int? estimatedMinutes,
    double? priorityScore,
    TaskTier? tier,
    TaskStatus? status,
    bool? isComplex,
    List<PlanStep>? plan,
    String? aiOutput,
    AiState? aiState,
    TaskPomodoro? pomodoro,
    String? source,
    Map<String, int>? notifIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
    DateTime? archivedAt,
  }) =>
      Task(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        deadline: clearDeadline ? null : (deadline ?? this.deadline),
        importance: importance ?? this.importance,
        estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
        priorityScore: priorityScore ?? this.priorityScore,
        tier: tier ?? this.tier,
        status: status ?? this.status,
        isComplex: isComplex ?? this.isComplex,
        plan: plan ?? this.plan,
        aiOutput: aiOutput ?? this.aiOutput,
        aiState: aiState ?? this.aiState,
        pomodoro: pomodoro ?? this.pomodoro,
        source: source ?? this.source,
        notifIds: notifIds ?? this.notifIds,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        completedAt: completedAt ?? this.completedAt,
        archivedAt: archivedAt ?? this.archivedAt,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'deadline': deadline == null ? null : Timestamp.fromDate(deadline!),
        'importance': importance,
        'estimatedMinutes': estimatedMinutes,
        'priorityScore': priorityScore,
        'tier': tier.name,
        'status': status.name,
        'isComplex': isComplex,
        'plan': plan.map((s) => s.toMap()).toList(),
        'aiOutput': aiOutput,
        'aiState': aiState.name,
        'pomodoro': pomodoro.toMap(),
        'source': source,
        'notifIds': notifIds,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
        'completedAt': completedAt == null ? null : Timestamp.fromDate(completedAt!),
        'archivedAt': archivedAt == null ? null : Timestamp.fromDate(archivedAt!),
      };

  static DateTime? _ts(dynamic v) =>
      v is Timestamp ? v.toDate() : (v is DateTime ? v : null);

  factory Task.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return Task(
      id: doc.id,
      title: (m['title'] ?? '') as String,
      description: m['description'] as String?,
      deadline: _ts(m['deadline']),
      importance: (m['importance'] ?? 2) as int,
      estimatedMinutes: (m['estimatedMinutes'] ?? 30) as int,
      priorityScore: ((m['priorityScore'] ?? 0) as num).toDouble(),
      tier: m['tier'] == 'top5' ? TaskTier.top5 : TaskTier.backlog,
      status: m['status'] == 'archived' ? TaskStatus.archived : TaskStatus.active,
      isComplex: (m['isComplex'] ?? false) as bool,
      plan: ((m['plan'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => PlanStep.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      aiOutput: m['aiOutput'] as String?,
      aiState: AiState.values.firstWhere(
        (s) => s.name == (m['aiState'] ?? 'none'),
        orElse: () => AiState.none,
      ),
      pomodoro: TaskPomodoro.fromMap(
        (m['pomodoro'] as Map?)?.cast<String, dynamic>(),
      ),
      source: (m['source'] ?? 'user') as String,
      notifIds: ((m['notifIds'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      createdAt: _ts(m['createdAt']) ?? DateTime.now(),
      updatedAt: _ts(m['updatedAt']),
      completedAt: _ts(m['completedAt']),
      archivedAt: _ts(m['archivedAt']),
    );
  }
}
