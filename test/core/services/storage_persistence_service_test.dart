import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/settings_write_queue.dart';
import 'package:kindling/core/services/storage_persistence_service.dart';
import 'package:kindling/features/settings/models/storage_persist_result.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../support/in_memory_local_store.dart';

void main() {
  group('StoragePersistenceService.requestPersistence', () {
    test('records granted in Hive settings', () async {
      final store = InMemoryLocalStore();
      final service = StoragePersistenceService(
        writeQueue: SettingsWriteQueue(store),
        persistFn: () async => StoragePersistResult.granted,
      );

      final result = await service.requestPersistence();

      expect(result, StoragePersistResult.granted);
      expect(store.settings.storagePersistResult, StoragePersistResult.granted);
    });

    test('records denied in Hive settings', () async {
      final store = InMemoryLocalStore();
      final service = StoragePersistenceService(
        writeQueue: SettingsWriteQueue(store),
        persistFn: () async => StoragePersistResult.denied,
      );

      final result = await service.requestPersistence();

      expect(result, StoragePersistResult.denied);
      expect(store.settings.storagePersistResult, StoragePersistResult.denied);
    });

    test('records unsupported in Hive settings', () async {
      final store = InMemoryLocalStore();
      final service = StoragePersistenceService(
        writeQueue: SettingsWriteQueue(store),
        persistFn: () async => StoragePersistResult.unsupported,
      );

      final result = await service.requestPersistence();

      expect(result, StoragePersistResult.unsupported);
      expect(
        store.settings.storagePersistResult,
        StoragePersistResult.unsupported,
      );
    });

    test('records unsupported when persistFn throws', () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(
          storagePersistResult: StoragePersistResult.unknown,
        ),
      );
      final service = StoragePersistenceService(
        writeQueue: SettingsWriteQueue(store),
        persistFn: () async => throw StateError('no storage'),
      );

      final result = await service.requestPersistence();

      expect(result, StoragePersistResult.unsupported);
      expect(
        store.settings.storagePersistResult,
        StoragePersistResult.unsupported,
      );
    });

    test('preserves other settings when recording result', () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(onboardingComplete: true),
      );
      final service = StoragePersistenceService(
        writeQueue: SettingsWriteQueue(store),
        persistFn: () async => StoragePersistResult.granted,
      );

      await service.requestPersistence();

      expect(store.settings.onboardingComplete, isTrue);
      expect(store.settings.storagePersistResult, StoragePersistResult.granted);
    });
  });
}
