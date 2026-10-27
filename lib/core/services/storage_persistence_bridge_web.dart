import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../features/settings/models/storage_persist_result.dart';

/// Web: call `navigator.storage.persist()` when the Storage Manager exists.
Future<StoragePersistResult> bridgeRequestPersistence() async {
  try {
    final granted = await web.window.navigator.storage.persist().toDart;
    return granted.toDart
        ? StoragePersistResult.granted
        : StoragePersistResult.denied;
  } on Object {
    return StoragePersistResult.unsupported;
  }
}
