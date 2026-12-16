import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/storage_persistence_service.dart';
import 'package:kindling/features/settings/models/storage_persist_result.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/deferred_settings_store.dart';

// Every settings writer reads the whole record, changes one field, and writes
// it back. The store here shows a write only once it finishes, so these tests
// pass only if the writers share one queue, not because Hive updates memory
// first.
void main() {
  late DeferredSettingsStore store;
  late Completer<StoragePersistResult> browserAnswer;
  late ProviderContainer container;

  setUp(() {
    store = DeferredSettingsStore(settings: const UserSettings());
    browserAnswer = Completer<StoragePersistResult>();
    container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        storagePersistFnProvider.overrideWithValue(() => browserAnswer.future),
      ],
    );
    addTearDown(container.dispose);
  });

  test(
    'a theme change made while persistence is in flight is not overwritten',
    () async {
      final request = container
          .read(storagePersistenceServiceProvider)
          .requestPersistence();
      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);

      browserAnswer.complete(StoragePersistResult.granted);
      await store.flush();
      expect(await request, StoragePersistResult.granted);
      await store.flush();

      expect(store.settings.theme, ThemePreference.dark);
      expect(store.settings.storagePersistResult, StoragePersistResult.granted);
    },
  );

  test(
    'dismissing the Home banner right after a theme change keeps both',
    () async {
      final when = DateTime.utc(2026, 12, 15, 12);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      final dismissed = container
          .read(guestStorageNudgeProvider.notifier)
          .dismissHomeNudge(now: when);
      await store.flush();
      await dismissed;
      await store.flush();

      expect(store.settings.theme, ThemePreference.dark);
      expect(store.settings.guestNudgeHomeDismissedAt, when);
      expect(container.read(guestStorageNudgeProvider), when);
    },
  );

  test(
    'a theme change right after dismissing the Home banner keeps both',
    () async {
      final when = DateTime.utc(2026, 12, 15, 12);

      final dismissed = container
          .read(guestStorageNudgeProvider.notifier)
          .dismissHomeNudge(now: when);
      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await store.flush();
      await dismissed;
      await store.flush();

      expect(store.settings.theme, ThemePreference.dark);
      expect(store.settings.guestNudgeHomeDismissedAt, when);
    },
  );
}
