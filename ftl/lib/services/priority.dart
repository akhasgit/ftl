import 'dart:math' as math;
import '../models/task.dart';
import '../models/user_settings.dart';

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double computePriorityScore(Task task, PriorityWeights w, {DateTime? now}) {
  final ref = now ?? DateTime.now();

  double urgency;
  if (task.deadline == null) {
    urgency = 0.3;
  } else {
    final hours = task.deadline!.difference(ref).inSeconds / 3600.0;
    urgency = _clamp01(1 - (hours / 168.0));
  }

  final importanceN = ((task.importance.clamp(1, 3)) - 1) / 2.0;
  final durationN = _clamp01(1 - (task.estimatedMinutes / 240.0));

  return w.deadline * urgency + w.importance * importanceN + w.duration * durationN;
}

class PrioritizedTasks {
  final List<Task> top5;
  final List<Task> backlog;
  const PrioritizedTasks({required this.top5, required this.backlog});
}

PrioritizedTasks prioritize(List<Task> tasks, PriorityWeights w, {DateTime? now}) {
  final scored = tasks
      .map((t) => t.copyWith(priorityScore: computePriorityScore(t, w, now: now)))
      .toList()
    ..sort((a, b) {
      final byScore = b.priorityScore.compareTo(a.priorityScore);
      if (byScore != 0) return byScore;
      // Tiebreak: earlier deadline first, then earlier createdAt
      final farFuture = DateTime(9999);
      final ad = a.deadline ?? farFuture;
      final bd = b.deadline ?? farFuture;
      final byDeadline = ad.compareTo(bd);
      if (byDeadline != 0) return byDeadline;
      return a.createdAt.compareTo(b.createdAt);
    });

  final cut = math.min(5, scored.length);
  return PrioritizedTasks(
    top5: scored.sublist(0, cut).map((t) => t.copyWith(tier: TaskTier.top5)).toList(),
    backlog: scored.sublist(cut).map((t) => t.copyWith(tier: TaskTier.backlog)).toList(),
  );
}
