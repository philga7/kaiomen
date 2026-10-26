import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_store_service.dart';
import '../models/user_stats.dart';

/// Sole owner of the Hive `UserStats` record (`current`).
///
/// Streak and XP providers write streak/XP fields only through this notifier.
/// Remote sync is a no-op seam until KIN-18 (after KIN-58 security rules).
class StatsNotifier extends Notifier<UserStats> {
  @override
  UserStats build() => ref.watch(localStoreServiceProvider).readStats();

  /// Persists [next] to Hive immediately, updates local state, then runs the
  /// no-op sync seam.
  Future<void> save(UserStats next) async {
    await ref.read(localStoreServiceProvider).writeStats(next);
    state = next;
    await syncStats(next);
  }

  /// Applies [transform] to the current stats and [save]s the result.
  Future<void> update(UserStats Function(UserStats current) transform) {
    return save(transform(state));
  }

  /// KIN-18: Firestore sync. No-op until security rules (KIN-58) and sync land.
  /// Higher `streak_count` / `total_xp` wins on conflict (spec §4).
  Future<void> syncStats(UserStats stats) async {}
}

final statsProvider = NotifierProvider<StatsNotifier, UserStats>(
  StatsNotifier.new,
);
