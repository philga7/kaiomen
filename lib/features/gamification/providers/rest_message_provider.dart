import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_store_service.dart';
import '../../../core/services/settings_write_queue.dart';
import '../../../core/utils/date_utils.dart';
import '../../settings/providers/settings_provider.dart';
import 'streak_provider.dart';

/// The local calendar day (`YYYY-MM-DD`) the Home rest message was last
/// dismissed on, or null (§5.5, KIN-28).
class RestMessageNotifier extends Notifier<String?> {
  @override
  String? build() => ref
      .watch(localStoreServiceProvider)
      .readSettings()
      .restMessageDismissedOn;

  /// Hides the message for today. It goes at once: if the save fails, the
  /// error is reported and the message stays hidden until a relaunch.
  Future<void> dismiss() async {
    final today = DateUtils.isoDay(ref.read(streakClockProvider)());
    state = today;
    try {
      await ref
          .read(settingsWriteQueueProvider)
          .write((latest) => latest.copyWith(restMessageDismissedOn: today));
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }
}

final restMessageProvider = NotifierProvider<RestMessageNotifier, String?>(
  RestMessageNotifier.new,
);

/// True on the reader's Sabbath day until they dismiss the message that day.
final showRestMessageProvider = Provider<bool>((ref) {
  // The streak rebuilds at local midnight, which brings this along.
  ref.watch(streakProvider);
  final clock = ref.watch(streakClockProvider);
  final now = clock();
  final today = DateUtils.isoDay(now);
  // That midnight refresh stops while Home is behind another screen or tab,
  // so on the way back run it if the day has changed. Deferred because a
  // resume lands mid-build, when providers can't be invalidated.
  ref.onResume(() {
    if (DateUtils.isoDay(clock()) == today) return;
    scheduleMicrotask(() {
      if (ref.mounted) ref.invalidate(streakProvider);
    });
  });
  final sabbathDay = ref.watch(settingsProvider.select((s) => s.sabbathDay));
  return DateUtils.isSabbath(now, sabbathDay) &&
      ref.watch(restMessageProvider) != today;
});
