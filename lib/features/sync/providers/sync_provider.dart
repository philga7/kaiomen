import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../../../core/services/progress_sync_service.dart';
import '../../../core/utils/saved_values.dart';
import '../../big_story/providers/big_story_provider.dart';
import '../../big_story/providers/quiz_results_provider.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../../gamification/providers/stats_provider.dart';
import '../../gamification/providers/streak_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/sync_state.dart';
import '../models/synced_progress.dart';

/// How long after the last change it is sent.
const _changeDelay = Duration(seconds: 5);

/// Showing the app again syncs at most this often.
const _shownInterval = Duration(minutes: 1);

/// The signed-in reader's uid. Null for a guest: guests stay on the device.
final _accountProvider = Provider<String?>(
  (ref) => ref.watch(
    authUserProvider.select((auth) {
      final user = auth.value;
      return user == null || user.isGuest ? null : user.uid;
    }),
  ),
);

/// Keeps a signed-in reader's progress and their account the same: at launch
/// or sign-in, after a change, and when the app is shown again.
///
/// Fire-and-forget: nothing waits for a sync or shows how it ended. A failed
/// one waits for the next of those moments.
class SyncNotifier extends Notifier<void> {
  bool _running = false;

  /// Asked for while one was running, so one more follows it.
  bool _again = false;

  /// What was on this device when [uid]'s last sync reached the account, until
  /// its result is saved here too. If that fails, only a change from this syncs
  /// before the next sign-in or showing.
  ({String uid, SyncedProgress progress})? _sent;

  Timer? _changeTimer;
  Timer? _shownTimer;

  @override
  void build() {
    ref.onDispose(() {
      _changeTimer?.cancel();
      _shownTimer?.cancel();
      _shownTimer = null;
    });
    if (ref.watch(_accountProvider) == null) return;
    for (final provider in <ProviderListenable<Object?>>[
      statsProvider,
      settingsProvider,
      bigStoryProvider,
      disciplineProvider,
      quizResultsProvider,
    ]) {
      ref.listen(provider, (_, _) => _syncSoon());
    }
    final lifecycle = AppLifecycleListener(onShow: _shown);
    ref.onDispose(lifecycle.dispose);
    // Deferred: a provider can't be changed while another is building.
    scheduleMicrotask(_sync);
  }

  void _syncSoon() {
    _changeTimer?.cancel();
    _changeTimer = Timer(_changeDelay, () => _sync(onlyIfChanged: true));
  }

  void _shown() {
    if (_shownTimer?.isActive ?? false) return;
    _shownTimer = Timer(_shownInterval, () {});
    unawaited(_sync());
  }

  /// One at a time, across accounts too: a new reader must not start from
  /// progress that is still being saved for the last one.
  Future<void> _sync({bool onlyIfChanged = false}) async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      var again = true;
      while (again && ref.mounted) {
        _again = false;
        again = await _syncOnce(onlyIfChanged: onlyIfChanged) || _again;
        onlyIfChanged = true;
      }
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    } finally {
      _running = false;
    }
  }

  /// Returns whether to go again at once, because progress changed meanwhile.
  Future<bool> _syncOnce({required bool onlyIfChanged}) async {
    final store = ref.read(localStoreServiceProvider);
    final saves = ref.read(pendingSavesProvider);
    final uid = ref.read(_accountProvider);
    if (uid == null) return false;
    // Whose progress this is, kept before anything is sent: they can sign out
    // before their first sync is saved here.
    if (store.readSyncState() == null) {
      await store.writeSyncState(SyncState(uid: uid));
    }

    bool signedIn() => ref.mounted && ref.read(_accountProvider) == uid;

    // Never from a half saved change. A quiz result is saved before its XP is
    // paid, and a merge that saw only the result would pay that XP too.
    while (saves.any) {
      await saves.idle;
    }
    if (!signedIn()) return false;
    final local = _savedProgress();
    final saved = store.readSyncState();
    final isTheirs = saved?.uid == uid;
    final sent = _sent;
    final last = sent?.uid == uid
        ? sent!.progress
        : isTheirs
        ? saved?.base
        : null;
    if (onlyIfChanged && last != null && local.sameAs(last)) return false;

    final synced = await ref
        .read(progressSyncServiceProvider)
        .sync(
          uid: uid,
          // Another reader's progress is replaced, never merged or sent.
          local: isTheirs ? local : const SyncedProgress(),
          base: isTheirs ? last : null,
          today: ref.read(streakClockProvider)(),
        );
    if (synced == null) return false;
    _sent = (uid: uid, progress: local);

    // Nothing is awaited between this and the writes in [_save].
    while (saves.any) {
      await saves.idle;
    }
    if (!signedIn()) return false;
    if (!_savedProgress().sameAs(local)) return true;

    // Progress first, state last: a crash in between only repeats the merge.
    if (await _save(synced, over: local)) {
      await store.writeSyncState(SyncState(uid: uid, base: synced));
      _sent = null;
    }
    return false;
  }

  SyncedProgress _savedProgress() {
    final store = ref.read(localStoreServiceProvider);
    return SyncedProgress(
      stats: store.readStats(),
      settings: store.readSettings(),
      bigStory: store.readBigStoryProgress(),
      discipline: store.readDisciplineProgress(),
      quizResults: store.readQuizResults(),
    );
  }

  /// Saves and shows what [synced] changes [over] local progress. Returns
  /// whether all of it is saved.
  ///
  /// Nothing is awaited until every write has started and its provider will
  /// read the new value. A chapter or quiz finished during the writes then
  /// builds on the merged progress, not over it.
  Future<bool> _save(
    SyncedProgress synced, {
    required SyncedProgress over,
  }) async {
    final store = ref.read(localStoreServiceProvider);
    final writes = <Future<void>>[];
    final changed = <ProviderOrFamily>[];
    void save(
      Object before,
      Object after,
      Future<void> Function() write,
      ProviderOrFamily provider,
    ) {
      if (sameSaved(before, after)) return;
      writes.add(write());
      changed.add(provider);
    }

    save(
      over.stats.toMap(),
      synced.stats.toMap(),
      () => store.writeStats(synced.stats),
      statsProvider,
    );
    save(
      over.bigStory.toMap(),
      synced.bigStory.toMap(),
      () => store.writeBigStoryProgress(synced.bigStory),
      bigStoryProvider,
    );
    save(
      over.discipline.toMap(),
      synced.discipline.toMap(),
      () => store.writeDisciplineProgress(synced.discipline),
      disciplineProvider,
    );
    save(
      over.quizResults.toMap(),
      synced.quizResults.toMap(),
      () => store.writeQuizResults(synced.quizResults),
      quizResultsProvider,
    );
    changed.forEach(ref.invalidate);
    final settingsSaved = ref
        .read(settingsProvider.notifier)
        .applySynced(synced.settings);

    try {
      await Future.wait(writes);
    } on Object {
      // The store has dropped what it couldn't save, so show what it holds.
      if (ref.mounted) changed.forEach(ref.invalidate);
      rethrow;
    }
    return settingsSaved;
  }
}

final syncProvider = NotifierProvider<SyncNotifier, void>(SyncNotifier.new);
