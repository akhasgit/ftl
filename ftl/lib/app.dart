import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/user_bootstrap_provider.dart';
import 'router.dart';
import 'theme/theme.dart';

class FtlApp extends ConsumerWidget {
  const FtlApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(userBootstrapProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'FTL',
      debugShowCheckedModeBanner: false,
      theme: FtlTheme.light(),
      darkTheme: FtlTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
