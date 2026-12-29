import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/services/analytics_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/guest_sign_in_provider.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/sync/providers/sync_provider.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(guestSignInProvider);
    ref.watch(analyticsCollectionProvider);
    // Kept running. Listened to, not watched: its changes redraw nothing here.
    ref.listen(syncProvider, (_, _) {});
    final themeMode = ref.watch(settingsProvider).themeMode;

    return MaterialApp.router(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
