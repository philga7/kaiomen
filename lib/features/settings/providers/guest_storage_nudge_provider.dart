import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/settings_write_queue.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../models/guest_storage_nudge.dart';

/// True with no user, so the nudge never waits for Firebase. While the user is
/// not known yet, false if the progress here belongs to an account.
final isGuestUserProvider = Provider<bool>((ref) {
  final auth = ref.watch(authUserProvider);
  if (auth.value case final user?) return user.isGuest;
  return auth.hasValue ||
      ref.watch(localStoreServiceProvider).readSyncState() == null;
});

final showProfileGuestNudgeProvider = Provider<bool>((ref) {
  return showProfileGuestNudge(isGuest: ref.watch(isGuestUserProvider));
});

/// Holds the Home-banner dismiss timestamp so UI rebuilds after dismiss.
class GuestStorageNudgeNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => ref
      .watch(localStoreServiceProvider)
      .readSettings()
      .guestNudgeHomeDismissedAt;

  Future<void> dismissHomeNudge({DateTime? now}) async {
    final when = (now ?? DateTime.now()).toUtc();
    await ref
        .read(settingsWriteQueueProvider)
        .write((latest) => latest.copyWith(guestNudgeHomeDismissedAt: when));
    state = when;
  }
}

final guestStorageNudgeProvider =
    NotifierProvider<GuestStorageNudgeNotifier, DateTime?>(
  GuestStorageNudgeNotifier.new,
);

final showHomeGuestNudgeProvider = Provider<bool>((ref) {
  final chapters = ref.watch(disciplineProvider).completedChapters.length;
  return showHomeGuestNudge(
    isGuest: ref.watch(isGuestUserProvider),
    completedChapterCount: chapters,
    homeDismissedAt: ref.watch(guestStorageNudgeProvider),
    now: DateTime.now().toUtc(),
  );
});
