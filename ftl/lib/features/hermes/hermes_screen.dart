import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/hermes_provider.dart';
import '../account/account_sheet.dart';
import 'session_tile.dart';

class HermesScreen extends ConsumerWidget {
  const HermesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(chatSessionsProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hermes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Account',
            onPressed: () => _openAccountSheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createNewChat(context, ref),
        child: const Icon(Icons.add),
      ),
      body: sessionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (sessions) {
          if (sessions.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome_outlined,
                      size: 64, color: cs.onSurfaceVariant),
                  const SizedBox(height: 16),
                  Text('Start a conversation',
                      style: tt.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Hermes can help with tasks, finances, and more.',
                    style: tt.bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: sessions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 2),
            itemBuilder: (_, i) => SessionTile(
              session: sessions[i],
              onTap: () => context.push('/hermes/chat/${sessions[i].id}'),
              onDelete: () => _deleteSession(ref, sessions[i].id),
            ),
          );
        },
      ),
    );
  }

  Future<void> _createNewChat(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(hermesRepositoryProvider);
    if (repo == null) return;
    final session = await repo.createSession();
    if (context.mounted) {
      context.push('/hermes/chat/${session.id}');
    }
  }

  Future<void> _deleteSession(WidgetRef ref, String sessionId) async {
    final repo = ref.read(hermesRepositoryProvider);
    await repo?.deleteSession(sessionId);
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
