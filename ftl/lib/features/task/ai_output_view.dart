import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/task.dart';
import '../../services/ai_service.dart';

class AiOutputView extends ConsumerWidget {
  final Task task;
  const AiOutputView({super.key, required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    if (task.aiState == AiState.error) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AI output', style: tt.titleLarge),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: cs.error),
                const SizedBox(width: 10),
                Expanded(child: Text('The AI run failed.', style: tt.bodyMedium)),
                TextButton(
                  onPressed: () => ref.read(aiServiceProvider).retryExecution(taskId: task.id),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (task.aiState == AiState.executing || task.aiState == AiState.planned) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AI output', style: tt.titleLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Text(
                task.aiState == AiState.planned
                    ? 'Queued — AI will start when this task is in your top 5.'
                    : 'AI is working on this…',
                style: tt.bodyMedium,
              ),
            ],
          ),
        ],
      );
    }

    if (task.aiOutput == null || task.aiOutput!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('AI output', style: tt.titleLarge)),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: task.aiOutput!));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied')),
                  );
                }
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.outline),
          ),
          child: MarkdownBody(data: task.aiOutput!, selectable: true),
        ),
      ],
    );
  }
}
