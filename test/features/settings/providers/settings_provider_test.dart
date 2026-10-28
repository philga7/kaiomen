import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/in_memory_local_store.dart';

void main() {
  test('a missing Hive theme stays on system', () {
    final container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(InMemoryLocalStore()),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(settingsProvider).themeMode, ThemeMode.system);
  });

  test(
    'theme mode follows Hive and writes back without clobbering settings',
    () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(
          theme: ThemePreference.dark,
          onboardingComplete: true,
        ),
      );
      final container = ProviderContainer(
        overrides: [localStoreServiceProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);

      expect(container.read(settingsProvider).themeMode, ThemeMode.dark);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      await pumpEventQueue();

      expect(store.settings.theme, ThemePreference.light);
      expect(store.settings.onboardingComplete, isTrue);
      expect(container.read(settingsProvider).themeMode, ThemeMode.light);
    },
  );
}
