import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_settings.dart';

class SettingsRepository {
  final FirebaseFirestore _db;
  final String uid;
  SettingsRepository(this._db, this.uid);

  DocumentReference<Map<String, dynamic>> get _doc =>
      _db.collection('users').doc(uid);

  Stream<UserSettings> watch() {
    return _doc.snapshots().map((d) {
      final data = d.data();
      if (data == null) return const UserSettings();
      final s = (data['settings'] as Map?)?.cast<String, dynamic>();
      return UserSettings.fromMap(s);
    });
  }

  Future<void> ensureExists(String? displayName) async {
    final snap = await _doc.get();
    if (!snap.exists) {
      await _doc.set({
        'displayName': displayName,
        'createdAt': FieldValue.serverTimestamp(),
        'settings': const UserSettings().toMap(),
      });
    }
  }

  Future<void> updateSettings(UserSettings s) async {
    await _doc.set({'settings': s.toMap()}, SetOptions(merge: true));
  }

  Future<void> setFcmToken(String token) async {
    await _doc.set({'fcmToken': token}, SetOptions(merge: true));
  }
}
