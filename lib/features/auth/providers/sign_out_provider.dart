import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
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
    final saves = ref.read(pendingSavesProvider);
    while (saves.any) {
      await saves.idle;
    }
    // Something was read while Google's side signed out. It stays, and Settings
    // asks the reader to sign in again to save it.
    if (!loseUnsaved && !sync.everythingSaved) {
      return SignOutOutcome.failed;
    }
    sync.forget();
    await _clearBrowser();
    return SignOutOutcome.signedOut;
  }

  Future<void> _clearBrowser() async {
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
}

/// Disposed with Settings, so an old failure is not shown on the next visit.
final signOutProvider =
    NotifierProvider.autoDispose<SignOutNotifier, SignOutProgress>(
      SignOutNotifier.new,
    );
