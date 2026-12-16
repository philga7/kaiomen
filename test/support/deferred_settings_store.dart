import 'dart:async';

import 'package:kindling/features/settings/models/user_settings.dart';

import 'in_memory_local_store.dart';

/// A store whose settings writes finish only when [flush] lets them, one at
/// a time in the order they were made. A write is visible to [readSettings]
/// only once it finishes, unlike Hive's synchronous in-memory update.
class DeferredSettingsStore extends InMemoryLocalStore {
  DeferredSettingsStore({super.settings});

  final _pending = <(UserSettings, Completer<void>)>[];

  @override
  Future<void> writeSettings(UserSettings value) {
    final done = Completer<void>();
    _pending.add((value, done));
    return done.future;
  }

  /// Finishes pending writes oldest first until none are left.
  Future<void> flush() async {
    for (var idle = 0; idle < 5;) {
      await Future<void>.delayed(Duration.zero);
      if (_pending.isEmpty) {
        idle++;
        continue;
      }
      idle = 0;
      final (value, done) = _pending.removeAt(0);
      settings = value;
      done.complete();
    }
  }
}
