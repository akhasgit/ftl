import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/plan_step.dart';
import '../../models/task.dart';
import '../../providers/tasks_provider.dart';
import '../../theme/colors.dart';

class PlanList extends ConsumerStatefulWidget {
  final Task task;
  const PlanList({super.key, required this.task});

  @override
  ConsumerState<PlanList> createState() => _PlanListState();
}

class _PlanListState extends ConsumerState<PlanList> {
  final _newStep = TextEditingController();

  @override
  void dispose() {
    _newStep.dispose();
    super.dispose();
  }

  Future<void> _toggle(int index) async {
    final repo = ref.read(taskRepositoryProvider);
    if (repo == null) return;
    final updated = List<PlanStep>.from(widget.task.plan);
    updated[index] = updated[index].copyWith(done: !updated[index].done);
    await repo.setPlan(widget.task.id, updated);
  }

  Future<void> _edit(int index) async {
    final controller = TextEditingController(text: widget.task.plan[index].text);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit step'),
        content: TextField(controller: controller, autofocus: true, maxLines: null),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    final repo = ref.read(taskRepositoryProvider);
    if (repo == null) return;
    final updated = List<PlanStep>.from(widget.task.plan);
    updated[index] = updated[index].copyWith(text: result);
    await repo.setPlan(widget.task.id, updated);
  }

  Future<void> _delete(int index) async {
    final repo = ref.read(taskRepositoryProvider);
    if (repo == null) return;
    final updated = List<PlanStep>.from(widget.task.plan)..removeAt(index);
    await repo.setPlan(widget.task.id, updated);
  }

  Future<void> _add() async {
    final text = _newStep.text.trim();
    if (text.isEmpty) return;
    final repo = ref.read(taskRepositoryProvider);
    if (repo == null) return;
    final updated = List<PlanStep>.from(widget.task.plan)
      ..add(PlanStep(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: text,
        owner: PlanStepOwner.user,
      ));
    _newStep.clear();
    await repo.setPlan(widget.task.id, updated);
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final repo = ref.read(taskRepositoryProvider);
    if (repo == null) return;
    final updated = List<PlanStep>.from(widget.task.plan);
    if (newIndex > oldIndex) newIndex -= 1;
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);
    await repo.setPlan(widget.task.id, updated);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final plan = widget.task.plan;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Plan', style: tt.titleLarge),
        const SizedBox(height: 10),
        if (plan.isEmpty && widget.task.aiState == AiState.planning)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Text('AI is drafting a plan…', style: tt.bodyMedium),
              ],
            ),
          ),
        ReorderableListView.builder(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: plan.length,
          onReorder: _reorder,
          itemBuilder: (context, i) {
            final step = plan[i];
            return Padding(
              key: ValueKey(step.id.isNotEmpty ? step.id : 'step-$i'),
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Checkbox(
                    value: step.done,
                    onChanged: (_) => _toggle(i),
                  ),
                  Expanded(
                    child: Text(
                      step.text,
                      style: step.done
                          ? tt.bodyMedium?.copyWith(
                              decoration: TextDecoration.lineThrough,
                              color: cs.onSurfaceVariant)
                          : tt.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _OwnerBadge(owner: step.owner),
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: () => _edit(i),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => _delete(i),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.drag_handle, size: 18),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newStep,
                decoration: const InputDecoration(
                  hintText: 'Add a step',
                  isDense: true,
                ),
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _add,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }
}

class _OwnerBadge extends StatelessWidget {
  final PlanStepOwner owner;
  const _OwnerBadge({required this.owner});
  @override
  Widget build(BuildContext context) {
    final ai = owner == PlanStepOwner.ai;
    final color = ai ? FtlColors.aiDone : FtlColors.aiWorking;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        ai ? 'AI' : 'You',
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
