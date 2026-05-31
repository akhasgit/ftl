import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../models/plan_step.dart';
import '../../theme/colors.dart';
import '../../widgets/deadline_label.dart';

class Top5Card extends StatelessWidget {
  final Task task;
  final int rank;
  const Top5Card({super.key, required this.task, required this.rank});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go('/task/${task.id}'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(rank.toString().padLeft(2, '0'),
                      style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(width: 12),
                  _ImportanceDot(importance: task.importance),
                  if (task.source == 'hermes') ...[
                    const SizedBox(width: 8),
                    Icon(Icons.auto_awesome, size: 14, color: cs.primary),
                  ],
                  const Spacer(),
                  _AiStatusChip(task: task),
                ],
              ),
              const SizedBox(height: 12),
              Text(task.title, style: tt.headlineMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  DeadlineLabel(deadline: task.deadline),
                  const SizedBox(width: 12),
                  Text('•', style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(width: 12),
                  Text('${task.estimatedMinutes} min',
                      style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ),
              if (_outputPreview(task) != null) ...[
                const SizedBox(height: 14),
                Text(
                  _outputPreview(task)!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _outputPreview(Task t) {
    if (t.aiOutput == null || t.aiOutput!.trim().isEmpty) return null;
    final firstLine = t.aiOutput!.split('\n').firstWhere(
          (l) => l.trim().isNotEmpty,
          orElse: () => '',
        );
    return firstLine.replaceAll(RegExp(r'^#+\s*'), '').trim();
  }
}

class _ImportanceDot extends StatelessWidget {
  final int importance;
  const _ImportanceDot({required this.importance});

  @override
  Widget build(BuildContext context) {
    final color = importance == 3
        ? FtlColors.needsYou
        : importance == 2
            ? FtlColors.aiWorking
            : FtlColors.aiDone;
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _AiStatusChip extends StatelessWidget {
  final Task task;
  const _AiStatusChip({required this.task});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final hasUnfinishedUserSteps = task.plan
        .any((s) => s.owner == PlanStepOwner.user && !s.done);

    Color color;
    String label;
    Widget? leading;

    switch (task.aiState) {
      case AiState.planning:
        color = FtlColors.aiWorking;
        label = 'Planning…';
        leading = const _Spinner();
      case AiState.planned:
        color = FtlColors.aiWorking;
        label = 'Queued';
      case AiState.executing:
        color = FtlColors.aiWorking;
        label = 'AI working…';
        leading = const _Spinner();
      case AiState.executed:
        if (hasUnfinishedUserSteps) {
          color = FtlColors.needsYou;
          label = 'Needs you';
        } else {
          color = FtlColors.aiDone;
          label = 'AI ready';
          leading = const Icon(Icons.check, size: 14, color: Colors.white);
        }
      case AiState.error:
        color = FtlColors.needsYou;
        label = 'AI error';
      case AiState.none:
        color = FtlColors.aiWorking;
        label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 6)],
          Text(label,
              style: tt.labelSmall?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 12,
      height: 12,
      child: CircularProgressIndicator(
        strokeWidth: 1.6,
        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}
