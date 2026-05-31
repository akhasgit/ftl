import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/task.dart';
import '../../widgets/deadline_label.dart';

class BacklogTile extends StatelessWidget {
  final Task task;
  const BacklogTile({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final planReady = task.aiState == AiState.planned ||
        task.aiState == AiState.executed ||
        task.aiState == AiState.executing;

    return InkWell(
      onTap: () => context.go('/task/${task.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      DeadlineLabel(deadline: task.deadline),
                      const SizedBox(width: 10),
                      Text('${task.estimatedMinutes} min',
                          style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                      if (planReady) ...[
                        const SizedBox(width: 10),
                        Text('• Plan ready',
                            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                      if (task.source == 'hermes') ...[
                        const SizedBox(width: 8),
                        Icon(Icons.auto_awesome, size: 12, color: cs.primary),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
