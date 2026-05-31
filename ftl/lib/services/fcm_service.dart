import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'settings_repository.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Foreground/background presentation of FCM payloads is handled by the OS;
  // local notifications service shows in-app banners for foreground.
}

class FcmService {
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _local;
  FcmService(this._messaging, this._local);

  Future<void> setup({required SettingsRepository settingsRepo}) async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true, badge: true, sound: true);

    final token = await _messaging.getToken();
    if (token != null) await settingsRepo.setFcmToken(token);
    _messaging.onTokenRefresh.listen(settingsRepo.setFcmToken);

    FirebaseMessaging.onMessage.listen((msg) async {
      final notif = msg.notification;
      if (notif == null) return;
      await _local.show(
        msg.hashCode,
        notif.title,
        notif.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'ftl_ai',
            'AI updates',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    });
  }
}

final fcmServiceProvider = Provider<FcmService>(
  (ref) => FcmService(FirebaseMessaging.instance, FlutterLocalNotificationsPlugin()),
);

