import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/fcm_service.dart';
import '../services/settings_repository.dart';
import 'auth_provider.dart';
import 'firestore_provider.dart';

/// Runs once per signed-in user: Firestore user doc + FCM wiring.
final userBootstrapProvider = FutureProvider<void>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return;

  final user = ref.watch(firebaseAuthProvider).currentUser;
  final settingsRepo = SettingsRepository(ref.watch(firestoreProvider), uid);
  await settingsRepo.ensureExists(user?.displayName);
  await ref.read(fcmServiceProvider).setup(settingsRepo: settingsRepo);
});
