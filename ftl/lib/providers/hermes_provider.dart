import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_session.dart';
import '../models/chat_message.dart';
import '../services/hermes_repository.dart';
import 'auth_provider.dart';
import 'firestore_provider.dart';

final hermesRepositoryProvider = Provider<HermesRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return HermesRepository(ref.watch(firestoreProvider), uid);
});

final chatSessionsProvider = StreamProvider<List<ChatSession>>((ref) {
  final repo = ref.watch(hermesRepositoryProvider);
  if (repo == null) return Stream.value(const <ChatSession>[]);
  return repo.watchSessions();
});

final chatMessagesProvider =
    StreamProvider.family<List<ChatMessage>, String>((ref, sessionId) {
  final repo = ref.watch(hermesRepositoryProvider);
  if (repo == null) return Stream.value(const <ChatMessage>[]);
  return repo.watchMessages(sessionId);
});
