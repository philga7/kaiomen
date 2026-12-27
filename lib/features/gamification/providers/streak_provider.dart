import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/sabbath_day.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/user_stats.dart';
import 'stats_provider.dart';

/// Streak milestones that the provider may expose when newly reached.
const streakMilestones = <int>[7, 30, 100, 365];

/// Days after today a stored lastReadDate may sit and still count as clock
/// skew. Two days covers the widest gap between time zones (26 hours can
/// span two date lines) plus a manually set clock; anything further is bad
/// data (KIN-158).
const _maxLastReadSkewDays = 2;

/// Injectable clock for streak day-boundary logic (override in tests).
final streakClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Snapshot of streak-related stats for the UI.
class StreakSnapshot {
  const StreakSnapshot({
    required this.streakCount,
    required this.longestStreak,
    required this.lastReadDate,
    required this.graceResetsUsed,
    required this.graceResetAvailable,
    this.reachedMilestone,
    this.newMilestone,
  });

  final int streakCount;
  final int longestStreak;
  final String? lastReadDate;
  final int graceResetsUsed;

  /// True when exactly one non-Sabbath day was missed and Grace Reset may run.
  final bool graceResetAvailable;

  /// Milestone newly crossed on the last `recordReading`, or the highest
  /// milestone the current streak has reached when rebuilding; null if none.
  final int? reachedMilestone;

  /// One-shot signal for the celebration (KIN-100): a milestone crossed by a
  /// read in this session that [StreakNotifier.consumeMilestone] has not
  /// taken yet. Unlike [reachedMilestone], a rebuild after the consume or a
  /// relaunch leaves it null, so a celebration never replays.
  final int? newMilestone;

  StreakSnapshot copyWith({
    int? streakCount,
    int? longestStreak,
    String? lastReadDate,
    int? graceResetsUsed,
    bool? graceResetAvailable,
    int? reachedMilestone,
    bool clearReachedMilestone = false,
    int? newMilestone,
    bool clearNewMilestone = false,
  }) {
    return StreakSnapshot(
      streakCount: streakCount ?? this.streakCount,
      longestStreak: longestStreak ?? this.longestStreak,
      lastReadDate: lastReadDate ?? this.lastReadDate,
      graceResetsUsed: graceResetsUsed ?? this.graceResetsUsed,
      graceResetAvailable: graceResetAvailable ?? this.graceResetAvailable,
      reachedMilestone: clearReachedMilestone
          ? null
          : reachedMilestone ?? this.reachedMilestone,
      newMilestone: clearNewMilestone
          ? null
          : newMilestone ?? this.newMilestone,
    );
  }
}

/// AsyncNotifier applying Sabbath Mode and Grace Reset per §5.4–5.5.
///
/// Persists only through [statsProvider]. No Firestore calls.
///
/// Callers that award a read must offer Grace Reset (when
/// [StreakSnapshot.graceResetAvailable]) **before** [recordReading]; otherwise
/// a single missed day silently starts a new streak at 1 (Phil decision 3).
class StreakNotifier extends AsyncNotifier<StreakSnapshot> {
  @override
  Future<StreakSnapshot> build() async {
    final stats = ref.watch(statsProvider);
    final clock = ref.watch(streakClockProvider);
    // A changed Sabbath day rebuilds the snapshot; the day itself is read
    // from the settings provider (the store may not be written yet).
    ref.watch(settingsProvider.select((s) => s.sabbathDay));
    final now = clock();
    _scheduleDayRolloverRefresh(now);
    ref.onCancel(_cancelDayRollover);
    ref.onDispose(_cancelDayRollover);
    ref.onResume(() => _scheduleDayRolloverRefresh(clock()));
    _clearHeldMilestoneIfStale(stats.streakCount);
    return _snapshotFromStats(stats, now, reachedMilestone: _heldMilestone);
  }

  /// Milestone from the most recent [recordReading]; cleared when the streak
  /// no longer qualifies, on Grace Reset, or when a read does not cross one.
  int? _heldMilestone;

  /// Milestone crossed by a read and not consumed yet; backs
  /// [StreakSnapshot.newMilestone]. In memory only, so a relaunch has none.
  int? _pendingCelebration;

  SabbathDay? get _sabbathDay => ref.read(settingsProvider).sabbathDay;

  DateTime Function() get _clock => ref.read(streakClockProvider);

  void _clearHeldMilestoneIfStale(int streakCount) {
    if (_heldMilestone != null && streakCount < _heldMilestone!) {
      _heldMilestone = null;
    }
    if (_pendingCelebration != null && streakCount < _pendingCelebration!) {
      _pendingCelebration = null;
    }
  }

  Timer? _dayRollover;

  /// Rebuild after local midnight so [graceResetAvailable] cannot go stale
  /// while the app stays open across a day boundary.
  ///
  /// The timer is cancelled when the last listener leaves, so a disposed
  /// screen does not leave a pending timer.
  void _scheduleDayRolloverRefresh(DateTime now) {
    _cancelDayRollover();
    final today = DateUtils.calendarDay(now);
    final nextMidnight = DateTime(today.year, today.month, today.day + 1);
    var delay = nextMidnight.difference(now);
    if (delay.isNegative) {
      delay = Duration.zero;
    }
    _dayRollover = Timer(delay, () {
      _dayRollover = null;
      ref.invalidateSelf();
    });
  }

  void _cancelDayRollover() {
    _dayRollover?.cancel();
    _dayRollover = null;
  }

  StreakSnapshot _snapshotFromStats(
    UserStats stats,
    DateTime now, {
    int? reachedMilestone,
  }) {
    final last = _parseIsoDay(stats.lastReadDate);
    final graceResetAvailable =
        last != null &&
        DateUtils.isGraceResetEligible(
          lastActivityDay: last,
          asOfDay: now,
          sabbathDay: _sabbathDay,
        );

    final milestone =
        reachedMilestone ?? _highestReachedMilestone(stats.streakCount);

    return StreakSnapshot(
      streakCount: stats.streakCount,
      longestStreak: stats.longestStreak,
      lastReadDate: stats.lastReadDate,
      graceResetsUsed: stats.graceResetsUsed,
      graceResetAvailable: graceResetAvailable,
      reachedMilestone: milestone,
      newMilestone: _pendingCelebration,
    );
  }

  /// Records a reading activity for the local calendar day of [now].
  ///
  /// If Grace Reset is eligible and has not been invoked, this starts a new
  /// streak at 1. UI must offer Grace Reset first when [graceResetAvailable].
  Future<void> recordReading({DateTime? now}) async {
    final asOf = now ?? _clock();
    final today = DateUtils.calendarDay(asOf);
    final todayIso = _isoDay(today);
    final stats = ref.read(statsProvider);
    final last = _parseIsoDay(stats.lastReadDate);

    // A lastReadDate up to [_maxLastReadSkewDays] after today (clock moved
    // back, time zone change) counts as already read: a negative day gap must
    // not extend or reset the streak, or award a milestone. Clamping to today
    // here would count that later day twice once the clock catches up
    // (KIN-99).
    final skewLimit = DateTime(
      today.year,
      today.month,
      today.day + _maxLastReadSkewDays,
    );
    if (stats.lastReadDate == todayIso ||
        (last != null && last.isAfter(today) && !last.isAfter(skewLimit))) {
      state = AsyncData(
        _snapshotFromStats(stats, asOf, reachedMilestone: _heldMilestone),
      );
      return;
    }

    // Further ahead is bad data (corrupt store, bad sync), not skew: left
    // alone it would freeze the streak until that date. Clamp the date to
    // today and keep the streak count as it is, with no +1 and no milestone,
    // so the reader loses nothing for data they didn't write and tomorrow's
    // read continues the streak (KIN-158).
    if (last != null && last.isAfter(skewLimit)) {
      _heldMilestone = null;
      await ref
          .read(statsProvider.notifier)
          .update((current) => current.copyWith(lastReadDate: todayIso));
      final updated = ref.read(statsProvider);
      state = AsyncData(_snapshotFromStats(updated, asOf));
      return;
    }

    final sabbathDay = _sabbathDay;

    var nextStreak = 1;
    if (last != null) {
      final reset = DateUtils.shouldResetStreak(
        lastActivityDay: last,
        asOfDay: asOf,
        sabbathDay: sabbathDay,
      );
      final graceEligible = DateUtils.isGraceResetEligible(
        lastActivityDay: last,
        asOfDay: asOf,
        sabbathDay: sabbathDay,
      );

      if (reset || graceEligible) {
        // Two+ misses, or one miss without invoking Grace Reset → start fresh.
        nextStreak = 1;
      } else {
        nextStreak = stats.streakCount + 1;
      }
    }

    final previousStreak = stats.streakCount;
    final longest = nextStreak > stats.longestStreak
        ? nextStreak
        : stats.longestStreak;
    final crossed = _milestoneCrossed(previousStreak, nextStreak);
    _heldMilestone = crossed;
    if (crossed != null) {
      _pendingCelebration = crossed;
    } else if (_pendingCelebration != null &&
        nextStreak < _pendingCelebration!) {
      // A reset drops an unconsumed milestone now, not at the next build,
      // so consumeMilestone() can't return it before that rebuild lands.
      _pendingCelebration = null;
    }

    await ref
        .read(statsProvider.notifier)
        .update(
          (current) => current.copyWith(
            streakCount: nextStreak,
            longestStreak: longest,
            lastReadDate: todayIso,
          ),
        );

    final updated = ref.read(statsProvider);
    state = AsyncData(
      _snapshotFromStats(updated, asOf, reachedMilestone: crossed),
    );

    // The streak never drops to 0: a late read restarts it at 1. That read
    // counts as the end of the old streak, not as a longer one.
    final analytics = ref.read(analyticsServiceProvider);
    if (nextStreak > previousStreak) {
      analytics.streakExtended(streakCount: nextStreak);
    } else {
      analytics.streakBroken(streakCount: previousStreak);
    }
    if (crossed != null) analytics.milestoneReached(days: crossed);

    if (last != null && nextStreak > 1) {
      await _logRestDays(last, today, sabbathDay);
    }
  }

  /// Logs each Sabbath between [last] and [today] that the streak just
  /// carried over as a rest day (KIN-170). The ledger keeps one per date.
  Future<void> _logRestDays(
    DateTime last,
    DateTime today,
    SabbathDay? sabbathDay,
  ) async {
    if (sabbathDay == null) return;
    final gap = DateUtils.calendarDaysBetween(last, today);
    for (var offset = 1; offset < gap; offset++) {
      final day = DateTime(last.year, last.month, last.day + offset);
      if (!DateUtils.isSabbath(day, sabbathDay)) continue;
      try {
        await ref.read(ledgerProvider.notifier).recordRestDay(day);
      } catch (_) {
        // The streak is saved; a missed history line must not undo it.
      }
    }
  }

  /// Returns the milestone a read newly crossed, once, and clears it so a
  /// rebuild or a second call cannot fire the celebration again (KIN-100).
  ///
  /// Gate the celebration on this return value, not on
  /// [StreakSnapshot.newMilestone] alone: the snapshot keeps the old value
  /// while the rebuild this call starts is in flight.
  int? consumeMilestone() {
    final milestone = _pendingCelebration;
    if (milestone == null) return null;
    _pendingCelebration = null;
    // Rebuild rather than set state: a rebuild already in flight (from the
    // stats write in recordReading) would otherwise land after this and
    // bring the consumed milestone back.
    ref.invalidateSelf();
    return milestone;
  }

  /// User-invoked Grace Reset: preserve streak, bridge the missed day, no +1.
  Future<void> invokeGraceReset({DateTime? now}) async {
    final asOf = now ?? _clock();
    final stats = ref.read(statsProvider);
    final last = _parseIsoDay(stats.lastReadDate);

    if (last == null ||
        !DateUtils.isGraceResetEligible(
          lastActivityDay: last,
          asOfDay: asOf,
          sabbathDay: _sabbathDay,
        )) {
      state = AsyncData(
        _snapshotFromStats(stats, asOf, reachedMilestone: _heldMilestone),
      );
      return;
    }

    final today = DateUtils.calendarDay(asOf);
    final bridged = DateTime(today.year, today.month, today.day - 1);
    final bridgedIso = _isoDay(bridged);

    // Grace Reset is not a milestone event — drop any held crossing.
    _heldMilestone = null;

    await ref
        .read(statsProvider.notifier)
        .update(
          (current) => current.copyWith(
            lastReadDate: bridgedIso,
            graceResetsUsed: current.graceResetsUsed + 1,
          ),
        );

    final updated = ref.read(statsProvider);
    state = AsyncData(_snapshotFromStats(updated, asOf));
    ref
        .read(analyticsServiceProvider)
        .graceResetUsed(streakCount: updated.streakCount);

    // The bridge moves lastReadDate past any Sabbath in the gap, so log
    // those rest days now; the next read will not see them (KIN-170). The
    // streak was kept over that Sabbath, so the line stays even if the
    // reader later lets the streak lapse. A failed log is not retried.
    await _logRestDays(last, today, _sabbathDay);
  }

  static String _isoDay(DateTime day) => DateUtils.isoDay(day);

  static DateTime? _parseIsoDay(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static int? _highestReachedMilestone(int streakCount) {
    int? best;
    for (final m in streakMilestones) {
      if (streakCount >= m) best = m;
    }
    return best;
  }

  static int? _milestoneCrossed(int previous, int next) {
    int? crossed;
    for (final m in streakMilestones) {
      if (previous < m && next >= m) crossed = m;
    }
    return crossed;
  }
}

final streakProvider = AsyncNotifierProvider<StreakNotifier, StreakSnapshot>(
  StreakNotifier.new,
  // Built from local data: retrying won't fix a failed read, and a finish
  // waiting on the snapshot would stall until the retries ran out.
  retry: (_, _) => null,
);
