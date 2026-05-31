import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/plan_step.dart';
import '../../providers/tasks_provider.dart';

class ArchivedDetailScreen extends ConsumerWidget {
  final String taskId;
  const ArchivedDetailScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(taskByIdProvider(taskId));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final repo = ref.watch(taskRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Archived'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: 'Restore',
            onPressed: () async {
              await repo?.restore(taskId);
              if (context.mounted) Navigator.pop(context);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete this task?'),
                  content: const Text('This can\'t be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (ok == true) {
                await repo?.delete(taskId);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: taskAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (task) {
          if (task == null) return const Center(child: Text('Task not found'));
          final df = DateFormat.yMMMd().add_jm();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(task.title, style: tt.headlineMedium),
              const SizedBox(height: 8),
              if (task.completedAt != null)
                Text('Completed ${df.format(task.completedAt!)}',
                    style: tt.bodySmall),
              const SizedBox(height: 20),
              if (task.plan.isNotEmpty) ...[
                Text('Plan', style: tt.titleMedium),
                const SizedBox(height: 8),
                for (final step in task.plan)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          step.done ? Icons.check_box : Icons.check_box_outline_blank,
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${step.text}  ${step.owner == PlanStepOwner.ai ? "· AI" : "· You"}',
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
              ],
              if (task.aiOutput != null && task.aiOutput!.trim().isNotEmpty) ...[
                Text('AI output', style: tt.titleMedium),
                const SizedBox(height: 8),
                MarkdownBody(data: task.aiOutput!),
                const SizedBox(height: 24),
              ],
              Text('Focus stats', style: tt.titleMedium),
              const SizedBox(height: 4),
              Text(
                '${task.pomodoro.sessionsCompleted} sessions  ·  ${(task.pomodoro.totalFocusSeconds / 60).toStringAsFixed(0)} min focused',
                style: tt.bodyMedium,
              ),
            ],
          );
        },
      ),
    );
  }
}
