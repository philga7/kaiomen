import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/models/storage_persist_result.dart';
import 'local_store_service.dart';
import 'storage_persistence_bridge.dart' as bridge;

typedef PersistFn = Future<StoragePersistResult> Function();

/// Requests durable browser storage and records the outcome in Hive settings.
///
/// Never throws to callers: bridge failures become [StoragePersistResult.unsupported].
class StoragePersistenceService {
  StoragePersistenceService({
    required LocalStoreService store,
    PersistFn? persistFn,
  })  : _store = store,
        _persistFn = persistFn ?? bridge.bridgeRequestPersistence;

  final LocalStoreService _store;
  final PersistFn _persistFn;

  Future<StoragePersistResult> requestPersistence() async {
    StoragePersistResult result;
    try {
      result = await _persistFn();
    } on Object {
      result = StoragePersistResult.unsupported;
    }
    final settings = _store.readSettings();
    await _store.writeSettings(
      settings.copyWith(storagePersistResult: result),
    );
    return result;
  }
}

final storagePersistenceServiceProvider =
    Provider<StoragePersistenceService>((ref) {
  return StoragePersistenceService(
    store: ref.watch(localStoreServiceProvider),
  );
});
