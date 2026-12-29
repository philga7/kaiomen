import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../models/user_stats.dart';

/// Sole owner of the Hive `UserStats` record (`current`).
///
/// Streak and XP providers write streak/XP fields only through this notifier.
/// Nothing here waits for the account: `syncProvider` watches for changes.
class StatsNotifier extends Notifier<UserStats> {
  @override
  UserStats build() => ref.watch(localStoreServiceProvider).readStats();

  /// Persists [next] to Hive immediately, then updates local state.
  Future<void> save(UserStats next) =>
      ref.read(pendingSavesProvider).track(() async {
        await ref.read(localStoreServiceProvider).writeStats(next);
        state = next;
      });

  /// Applies [transform] to the current stats and [save]s the result.
  Future<void> update(UserStats Function(UserStats current) transform) {
    return save(transform(state));
  }
}

final statsProvider = NotifierProvider<StatsNotifier, UserStats>(
  StatsNotifier.new,
);
