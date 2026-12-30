import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../../../core/services/progress_sync_service.dart';
import '../../../core/services/settings_write_queue.dart';
import '../../big_story/providers/big_story_provider.dart';
import '../../big_story/providers/quiz_results_provider.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../../gamification/providers/rest_message_provider.dart';
import '../../gamification/providers/stats_provider.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../../settings/models/user_settings.dart';
import '../../settings/providers/guest_storage_nudge_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../sync/models/sync_state.dart';
import '../../sync/providers/sync_provider.dart';
import 'account_status_provider.dart';

/// Call before the app opens. Finishes a sign-out that was cut off, such as by
/// closing the tab, before anyone reads on top of what it left. Never throws:
/// if it can't, Settings still offers to try again.
Future<void> finishSignOut(LocalStoreService store) async {
  if (store.readSyncState()?.uid != SyncState.clearing.uid) return;
  try {
    await _clearReader(store, SettingsWriteQueue(store));
  } on Object catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stackTrace),
    );
  }
}

/// Keeps only the theme and the "Share how you use Kaiomen" switch.
Future<void> _clearReader(
  LocalStoreService store,
  SettingsWriteQueue settings,
) async {
  // First and last, so a clear that stops halfway is never merged into the
  // account that signs in next.
  await store.writeSyncState(SyncState.clearing);
  await store.clearProgress();
  await settings.write(
    (latest) => UserSettings(
      theme: latest.theme,
      analyticsEnabled: latest.analyticsEnabled,
    ),
  );
  await store.clearSyncState();
}

Future<void> _savesDone(Ref ref) async {
  final saves = ref.read(pendingSavesProvider);
  while (saves.any) {
    await saves.idle;
  }
}

/// Call once the reader is signed out and [_savesDone].
Future<void> _clearBrowser(Ref ref) async {
  ref.read(syncProvider.notifier).forget();
  try {
    await _clearReader(
      ref.read(localStoreServiceProvider),
      ref.read(settingsWriteQueueProvider),
    );
  } finally {
    for (final provider in <ProviderOrFamily>[
      statsProvider,
      quizResultsProvider,
      bigStoryProvider,
      disciplineProvider,
      ledgerProvider,
      settingsProvider,
      restMessageProvider,
      guestStorageNudgeProvider,
      onboardingProvider,
      accountStatusProvider,
    ]) {
      ref.invalidate(provider);
    }
  }
}

enum SignOutOutcome {
  signedOut,

  /// The account is missing something that is on this device, so nothing was
  /// done. Ask the reader before calling again with `loseUnsaved`.
  notSaved,
  failed,
}

enum SignOutProgress { idle, running, failed }

/// Signs a Google reader out and leaves nothing of theirs on this browser, so
/// the next person on a shared computer starts fresh.
class SignOutNotifier extends Notifier<SignOutProgress> {
  @override
  SignOutProgress build() => SignOutProgress.idle;

  /// Never throws. Null when one is already running.
  Future<SignOutOutcome?> signOut({bool loseUnsaved = false}) async {
    if (state == SignOutProgress.running) return null;
    // The reader can leave Settings while the last sync runs.
    final link = ref.keepAlive();
    state = SignOutProgress.running;
    var outcome = SignOutOutcome.failed;
    try {
      outcome = await _signOut(loseUnsaved: loseUnsaved);
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    } finally {
      if (ref.mounted) {
        state = outcome == SignOutOutcome.failed
            ? SignOutProgress.failed
            : SignOutProgress.idle;
      }
      link.close();
    }
    return outcome;
  }

  Future<SignOutOutcome> _signOut({required bool loseUnsaved}) async {
    final sync = ref.read(syncProvider.notifier);
    if (!loseUnsaved && !await sync.saveToAccount()) {
      return SignOutOutcome.notSaved;
    }
    // Before clearing: a sync must not see an empty browser and an account.
    if (!await ref.read(authServiceProvider).signOut()) {
      return SignOutOutcome.failed;
    }
    await _savesDone(ref);
    // Something was read while Google's side signed out. It stays, and Settings
    // asks the reader to sign in again to save it.
    if (!loseUnsaved && !sync.everythingSaved) {
      return SignOutOutcome.failed;
    }
    await _clearBrowser(ref);
    // A delete that failed earlier was theirs too.
    ref.invalidate(deleteAccountProvider);
    return SignOutOutcome.signedOut;
  }
}

/// Disposed with Settings, so an old failure is not shown on the next visit.
final signOutProvider =
    NotifierProvider.autoDispose<SignOutNotifier, SignOutProgress>(
      SignOutNotifier.new,
    );

class DeleteAccountState {
  const DeleteAccountState({
    this.isRunning = false,
    this.failedFor,
    this.isOnlyClearing = false,
  });

  final bool isRunning;

  /// The uid whose account the last try could not finish deleting.
  final String? failedFor;

  /// Whether the account was deleted, and only clearing this browser failed.
  final bool isOnlyClearing;
}

/// Deletes a Google reader's account and everything saved in it, then leaves
/// nothing of theirs on this browser.
///
/// Not disposed with Settings: a reader who left must still find out that it
/// failed.
class DeleteAccountNotifier extends Notifier<DeleteAccountState> {
  /// Whose saved data is deleted, for a retry after Firebase deleted the user
  /// but its reply was lost.
  String? _dataDeletedFor;

  @override
  DeleteAccountState build() => const DeleteAccountState();

  /// Whether the account is deleted and this browser cleared. Never throws.
  /// Await nothing between the tap and this call, or the browser blocks
  /// Google's window.
  Future<bool> deleteAccount() async {
    final user = ref.read(authUserProvider).value;
    if (state.isRunning || user == null || user.isGuest) return false;
    final uid = user.uid;
    state = const DeleteAccountState(isRunning: true);

    var ended = DeleteAccountState(failedFor: uid);
    var isDeleted = false;
    try {
      final check = await ref.read(authServiceProvider).confirmWithGoogle(uid);
      if (check == GoogleCheck.cancelled) {
        ended = const DeleteAccountState();
        return false;
      }
      // An account that is gone counts as deleted only if this did it, and no
      // sync has put anything back since.
      final saved = ref.read(localStoreServiceProvider).readSyncState();
      final wasDeletedHere =
          _dataDeletedFor == uid &&
          saved != null &&
          saved.uid == uid &&
          saved.recordMayBeGone;
      if (check == GoogleCheck.failed ||
          (check == GoogleCheck.gone && !wasDeletedHere)) {
        return false;
      }
      return await ref.read(syncProvider.notifier).whileStopped(uid, () async {
        if (check == GoogleCheck.confirmed && !await _deleteOnServer(uid)) {
          return false;
        }
        isDeleted = true;
        await _savesDone(ref);
        await _clearBrowser(ref);
        ended = const DeleteAccountState();
        return true;
      });
    } on Object catch (error, stackTrace) {
      if (isDeleted) {
        ended = DeleteAccountState(failedFor: uid, isOnlyClearing: true);
      }
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return false;
    } finally {
      if (ref.mounted) state = ended;
    }
  }

  /// The user goes last: without one, nothing else could be deleted.
  Future<bool> _deleteOnServer(String uid) async {
    if (!await ref.read(progressSyncServiceProvider).deleteAccountData(uid)) {
      return false;
    }
    _dataDeletedFor = uid;
    return ref.read(authServiceProvider).deleteUser(uid);
  }
}

final deleteAccountProvider =
    NotifierProvider<DeleteAccountNotifier, DeleteAccountState>(
      DeleteAccountNotifier.new,
    );
