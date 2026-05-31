import 'package:cloud_firestore/cloud_firestore.dart';

class ChatSession {
  final String id;
  final String hermesSessionId;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ChatSession({
    required this.id,
    required this.hermesSessionId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'hermesSessionId': hermesSessionId,
        'title': title,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  static DateTime _ts(dynamic v) =>
      v is Timestamp ? v.toDate() : (v is DateTime ? v : DateTime.now());

  factory ChatSession.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return ChatSession(
      id: doc.id,
      hermesSessionId: (m['hermesSessionId'] ?? '') as String,
      title: (m['title'] ?? 'New chat') as String,
      createdAt: _ts(m['createdAt']),
      updatedAt: _ts(m['updatedAt']),
    );
  }
}
