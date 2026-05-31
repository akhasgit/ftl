import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../providers/tasks_provider.dart';
import '../../widgets/deadline_label.dart';
import 'ai_output_view.dart';
import 'plan_list.dart';
import 'pomodoro_widget.dart';

class TaskDetailScreen extends ConsumerWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(taskByIdProvider(taskId));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text(''),
        actions: [
          taskAsync.maybeWhen(
            data: (task) => task == null
                ? const SizedBox.shrink()
                : TextButton.icon(
                    onPressed: () async {
                      final repo = ref.read(taskRepositoryProvider);
                      await repo?.markComplete(taskId);
                      if (context.mounted) context.go('/');
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Complete'),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: taskAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (task) {
          if (task == null) return const Center(child: Text('Task not found'));
          final isTop5 = task.tier == TaskTier.top5;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            children: [
              Text(task.title, style: tt.headlineLarge),
              const SizedBox(height: 6),
              Row(
                children: [
                  DeadlineLabel(deadline: task.deadline),
                  const SizedBox(width: 12),
                  Text('${task.estimatedMinutes} min',
                      style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ),
              if (task.description != null) ...[
                const SizedBox(height: 12),
                Text(task.description!, style: tt.bodyMedium),
              ],
              const SizedBox(height: 28),
              if (isTop5) ...[
                Center(child: PomodoroWidget(taskId: task.id)),
                const SizedBox(height: 32),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.outline),
                  ),
                  child: Text(
                    'AI starts working on this once it reaches your top 5.',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              PlanList(task: task),
              if (isTop5) ...[
                const SizedBox(height: 32),
                AiOutputView(task: task),
              ],
            ],
          );
        },
      ),
    );
  }
}
