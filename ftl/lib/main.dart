import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'providers/tasks_provider.dart';
import 'services/notifications_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAppCheck.instance.activate(
    androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.deviceCheck,
  );

  final container = ProviderContainer();

  await container.read(notificationsServiceProvider).init();
  await container.read(notificationsServiceProvider).requestPermissions();

  // Keep deadline reminders in sync with the active task stream.
  container.listen<AsyncValue<List<dynamic>>>(rawTasksProvider, (prev, next) {
    final tasks = next.asData?.value;
    if (tasks == null) return;
    container
        .read(notificationsServiceProvider)
        .syncDeadlineReminders(tasks.cast());
  });

  runApp(UncontrolledProviderScope(container: container, child: const FtlApp()));
}
