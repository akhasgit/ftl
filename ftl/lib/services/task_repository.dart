import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task.dart';
import '../models/plan_step.dart';

class TaskRepository {
  final FirebaseFirestore _db;
  final String uid;

  TaskRepository(this._db, this.uid);

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users').doc(uid).collection('tasks');

  Stream<List<Task>> watchActive() {
    return _col
        .where('status', isEqualTo: 'active')
        .orderBy('priorityScore', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Task.fromDoc).toList());
  }

  Stream<List<Task>> watchArchived() {
    return _col
        .where('status', isEqualTo: 'archived')
        .orderBy('archivedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Task.fromDoc).toList());
  }

  Stream<Task?> watchTask(String id) {
    return _col.doc(id).snapshots().map((d) => d.exists ? Task.fromDoc(d) : null);
  }

  Future<String> createTask({
    required String title,
    String? description,
    DateTime? deadline,
    required int importance,
    int? estimatedMinutes,
  }) async {
    final doc = _col.doc();
    final now = DateTime.now();
    final t = Task(
      id: doc.id,
      title: title,
      description: description,
      deadline: deadline,
      importance: importance,
      estimatedMinutes: estimatedMinutes ?? 30,
      aiState: AiState.planning,
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(t.toMap());
    return doc.id;
  }

  Future<void> updateTask(String id, Map<String, dynamic> patch) async {
    patch['updatedAt'] = Timestamp.fromDate(DateTime.now());
    await _col.doc(id).update(patch);
  }

  Future<void> setPlan(String id, List<PlanStep> plan) =>
      updateTask(id, {'plan': plan.map((s) => s.toMap()).toList()});

  Future<void> markComplete(String id) async {
    final now = DateTime.now();
    await _col.doc(id).update({
      'status': 'archived',
      'completedAt': Timestamp.fromDate(now),
      'archivedAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
  }

  Future<void> restore(String id) async {
    await _col.doc(id).update({
      'status': 'active',
      'archivedAt': null,
      'completedAt': null,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> updatePomodoro(String id, int sessionsCompleted, int totalFocusSeconds) =>
      updateTask(id, {
        'pomodoro': {
          'sessionsCompleted': sessionsCompleted,
          'totalFocusSeconds': totalFocusSeconds,
        },
      });

  Future<void> setNotifId(String id, String key, int? notificationId) async {
    if (notificationId == null) {
      await _col.doc(id).update({'notifIds.$key': FieldValue.delete()});
    } else {
      await _col.doc(id).update({'notifIds.$key': notificationId});
    }
  }
}
