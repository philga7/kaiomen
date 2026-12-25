import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'streak_provider.dart';

/// The streak milestone the Home card is showing, or null (KIN-159).
///
/// In memory only: a closed card, or one never seen, is gone on relaunch.
class MilestoneCardNotifier extends Notifier<int?> {
  /// Streak count when the card appeared; a different count takes it down.
  int? _streakCount;

  @override
  int? build() {
    // Deferred, so it never runs while a provider is building: the first
    // call comes from inside this build, and taking the milestone
    // invalidates the streak. Fired at once because Home may first ask after
    // the read, when it was never opened before it.
    ref.listen(
      streakProvider,
      (_, _) => scheduleMicrotask(_sync),
      fireImmediately: true,
    );
    return null;
  }

  void _sync() {
    if (!ref.mounted) return;
    final snapshot = ref.read(streakProvider).value;
    if (snapshot == null) return;
    if (state != null && snapshot.streakCount != _streakCount) state = null;
    if (snapshot.newMilestone == null) return;
    // The snapshot can still carry a milestone already taken, so only the
    // returned value counts.
    final milestone = ref.read(streakProvider.notifier).consumeMilestone();
    // A read reaches a milestone exactly. A higher count means the streak
    // moved on before the card was ever asked for, so it is too late.
    if (milestone == null || milestone != snapshot.streakCount) return;
    _streakCount = snapshot.streakCount;
    state = milestone;
  }

  void dismiss() => state = null;
}

final milestoneCardProvider = NotifierProvider<MilestoneCardNotifier, int?>(
  MilestoneCardNotifier.new,
);
