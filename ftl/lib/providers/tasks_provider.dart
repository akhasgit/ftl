import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task.dart';
import '../models/user_settings.dart';
import '../services/priority.dart';
import '../services/task_repository.dart';
import '../services/settings_repository.dart';
import 'auth_provider.dart';
import 'firestore_provider.dart';

final taskRepositoryProvider = Provider<TaskRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return TaskRepository(ref.watch(firestoreProvider), uid);
});

final settingsRepositoryProvider = Provider<SettingsRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return SettingsRepository(ref.watch(firestoreProvider), uid);
});

final settingsProvider = StreamProvider<UserSettings>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  if (repo == null) return Stream.value(const UserSettings());
  return repo.watch();
});

final rawTasksProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  if (repo == null) return Stream.value(const <Task>[]);
  return repo.watchActive();
});

final archivedTasksProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  if (repo == null) return Stream.value(const <Task>[]);
  return repo.watchArchived();
});

/// Recomputes priorityScore client-side so the ordering reflects real-time elapsed
/// time. Tier shown here is for display only; the server-side rebalanceTiers
/// function owns the persisted `tier` field used by executeTask triggers.
final prioritizedTasksProvider = Provider<PrioritizedTasks>((ref) {
  final tasks = ref.watch(rawTasksProvider).asData?.value ?? const <Task>[];
  final weights =
      ref.watch(settingsProvider).asData?.value.priorityWeights ?? const PriorityWeights();
  return prioritize(tasks, weights);
});

final top5Provider = Provider<List<Task>>(
  (ref) => ref.watch(prioritizedTasksProvider).top5,
);

final backlogProvider = Provider<List<Task>>(
  (ref) => ref.watch(prioritizedTasksProvider).backlog,
);

final taskByIdProvider = StreamProvider.family<Task?, String>((ref, id) {
  final repo = ref.watch(taskRepositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.watchTask(id);
});
