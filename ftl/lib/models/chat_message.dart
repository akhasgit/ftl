import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String role; // "user" or "assistant"
  final String content;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  bool get isUser => role == 'user';

  Map<String, dynamic> toMap() => {
        'role': role,
        'content': content,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  static DateTime _ts(dynamic v) =>
      v is Timestamp ? v.toDate() : (v is DateTime ? v : DateTime.now());

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return ChatMessage(
      id: doc.id,
      role: (m['role'] ?? 'user') as String,
      content: (m['content'] ?? '') as String,
      createdAt: _ts(m['createdAt']),
    );
  }
}
