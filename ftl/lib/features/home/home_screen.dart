import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/tasks_provider.dart';
import '../../widgets/empty_state.dart';
import '../account/account_sheet.dart';
import '../archive/archive_drawer.dart';
import 'add_task_sheet.dart';
import 'backlog_tile.dart';
import 'top5_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawAsync = ref.watch(rawTasksProvider);
    final top5 = ref.watch(top5Provider);
    final backlog = ref.watch(backlogProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      endDrawer: const ArchiveDrawer(),
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Account',
            onPressed: () => _openAccountSheet(context),
          ),
          Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.inventory_2_outlined),
              tooltip: 'Archive',
              onPressed: () => Scaffold.of(ctx).openEndDrawer(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddTask(context),
        child: const Icon(Icons.add),
      ),
      body: rawAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          title: 'Couldn\'t load tasks',
          subtitle: e.toString(),
          icon: Icons.error_outline,
        ),
        data: (tasks) {
          if (tasks.isEmpty) {
            return EmptyState(
              title: 'Add your first task',
              subtitle: 'FTL will plan it for you and do the AI-doable parts.',
              icon: Icons.auto_awesome_outlined,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            children: [
              if (top5.isNotEmpty) ...[
                _SectionLabel(text: 'Now', style: tt.labelMedium),
                const SizedBox(height: 10),
                for (int i = 0; i < top5.length; i++) ...[
                  Top5Card(task: top5[i], rank: i + 1),
                  if (i < top5.length - 1) const SizedBox(height: 14),
                ],
              ],
              if (backlog.isNotEmpty) ...[
                const SizedBox(height: 32),
                _SectionLabel(text: 'Later', style: tt.labelMedium),
                const SizedBox(height: 4),
                Container(
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      for (int i = 0; i < backlog.length; i++) ...[
                        BacklogTile(task: backlog[i]),
                        if (i < backlog.length - 1)
                          Divider(color: cs.outline, height: 1),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openAddTask(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddTaskSheet(),
    );
  }

  void _openAccountSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AccountSheet(),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const _SectionLabel({required this.text, this.style});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Text(text.toUpperCase(), style: style),
    );
  }
}
