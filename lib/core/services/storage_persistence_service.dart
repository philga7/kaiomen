import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/models/storage_persist_result.dart';
import 'settings_write_queue.dart';
import 'storage_persistence_bridge.dart' as bridge;

typedef PersistFn = Future<StoragePersistResult> Function();

/// Requests durable browser storage and records the outcome in Hive settings.
///
/// Bridge failures become [StoragePersistResult.unsupported]. The result is
/// saved through [writeQueue], so it never overwrites a settings change made
/// while the browser was answering. In the app, [writeQueue] must be the
/// shared queue from [settingsWriteQueueProvider]; a separate queue would
/// race every other settings writer.
class StoragePersistenceService {
  StoragePersistenceService({
    required SettingsWriteQueue writeQueue,
    PersistFn? persistFn,
  })  : _writeQueue = writeQueue,
        _persistFn = persistFn ?? bridge.bridgeRequestPersistence;

  final SettingsWriteQueue _writeQueue;
  final PersistFn _persistFn;

  Future<StoragePersistResult> requestPersistence() async {
    StoragePersistResult result;
    try {
      result = await _persistFn();
    } on Object {
      result = StoragePersistResult.unsupported;
    }
    await _writeQueue.write(
      (latest) => latest.copyWith(storagePersistResult: result),
    );
    return result;
  }
}

/// The browser call behind [StoragePersistenceService]. Tests override it to
/// control when the browser answers without replacing the service wiring.
final storagePersistFnProvider = Provider<PersistFn>(
  (ref) => bridge.bridgeRequestPersistence,
);

final storagePersistenceServiceProvider =
    Provider<StoragePersistenceService>((ref) {
  return StoragePersistenceService(
    writeQueue: ref.watch(settingsWriteQueueProvider),
    persistFn: ref.watch(storagePersistFnProvider),
  );
});
