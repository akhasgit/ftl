import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_session.dart';
import '../models/chat_message.dart';

class HermesRepository {
  final FirebaseFirestore _db;
  final String uid;

  HermesRepository(this._db, this.uid);

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection('users').doc(uid).collection('hermes_sessions');

  CollectionReference<Map<String, dynamic>> _messages(String sessionId) =>
      _sessions.doc(sessionId).collection('messages');

  Stream<List<ChatSession>> watchSessions() {
    return _sessions
        .orderBy('updatedAt', descending: true)
        .limit(20)
        .snapshots()
        .map((s) => s.docs.map(ChatSession.fromDoc).toList());
  }

  Stream<List<ChatMessage>> watchMessages(String sessionId) {
    return _messages(sessionId)
        .orderBy('createdAt', descending: false)
        .limit(50)
        .snapshots()
        .map((s) => s.docs.map(ChatMessage.fromDoc).toList());
  }

  Future<ChatSession> createSession({String? hermesSessionId}) async {
    final doc = _sessions.doc();
    final now = DateTime.now();
    final session = ChatSession(
      id: doc.id,
      hermesSessionId: hermesSessionId ?? '',
      title: 'New chat',
      createdAt: now,
      updatedAt: now,
    );
    await doc.set(session.toMap());
    return session;
  }

  Future<void> updateSessionTitle(String sessionId, String title) async {
    await _sessions.doc(sessionId).update({
      'title': title,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> updateHermesSessionId(
      String sessionId, String hermesSessionId) async {
    await _sessions.doc(sessionId).update({
      'hermesSessionId': hermesSessionId,
    });
  }

  Future<void> addMessage({
    required String sessionId,
    required String role,
    required String content,
  }) async {
    final doc = _messages(sessionId).doc();
    final msg = ChatMessage(
      id: doc.id,
      role: role,
      content: content,
      createdAt: DateTime.now(),
    );
    await doc.set(msg.toMap());

    await _sessions.doc(sessionId).update({
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    await _trimMessages(sessionId);
  }

  Future<void> _trimMessages(String sessionId, {int keep = 50}) async {
    final snap = await _messages(sessionId)
        .orderBy('createdAt', descending: true)
        .get();
    if (snap.docs.length <= keep) return;
    final batch = _db.batch();
    for (final doc in snap.docs.skip(keep)) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> deleteSession(String sessionId) async {
    final msgs = await _messages(sessionId).get();
    final batch = _db.batch();
    for (final doc in msgs.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_sessions.doc(sessionId));
    await batch.commit();
  }
}
