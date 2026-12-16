import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/models/user_settings.dart';
import 'local_store_service.dart';

/// Runs every settings write one at a time.
///
/// Settings are stored as one record, so each write reads the whole record,
/// changes its own field, and saves it back. Each queued write reads the
/// latest settings when it runs, so writers that share this queue never save
/// a stale field over a newer one, whatever the store does in memory.
class SettingsWriteQueue {
  SettingsWriteQueue(this._store);

  final LocalStoreService _store;
  Future<void> _tail = Future<void>.value();

  /// Queues [change] behind every earlier write and returns that write.
  /// An error reaches the returned future only; later writes still run.
  Future<void> write(UserSettings Function(UserSettings latest) change) {
    final write = _tail.then((_) async {
      await _store.writeSettings(change(_store.readSettings()));
    });
    _tail = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }
}

/// The one settings write queue for the app. Every settings writer uses it.
final settingsWriteQueueProvider = Provider<SettingsWriteQueue>(
  (ref) => SettingsWriteQueue(ref.watch(localStoreServiceProvider)),
);
