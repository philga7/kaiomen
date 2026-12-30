import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../../../core/services/progress_sync_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/saved_values.dart';
import '../../big_story/providers/big_story_provider.dart';
import '../../big_story/providers/quiz_results_provider.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../../gamification/providers/stats_provider.dart';
import '../../gamification/providers/streak_provider.dart';
import '../../ledger/models/ledger_entry.dart';
import '../../ledger/providers/ledger_provider.dart';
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

/// The uid of an account whose delete was begun and not finished, here or on
/// another device. Null if there is none.
class UnfinishedDeleteNotifier extends Notifier<String?> {
  @override
  String? build() {
    final saved = ref.watch(localStoreServiceProvider).readSyncState();
    return saved != null && saved.recordMayBeGone ? saved.uid : null;
  }

  void found(String uid) => state = uid;
}

final unfinishedDeleteProvider =
    NotifierProvider<UnfinishedDeleteNotifier, String?>(
      UnfinishedDeleteNotifier.new,
    );

/// Keeps a signed-in reader's progress and their account the same: at launch
/// or sign-in, after a change, and when the app is shown again.
///
/// Fire-and-forget: nothing waits for a sync or shows how it ended. A failed
/// one waits for the next of those moments.
///
/// The state is whether the account has everything that is on this device.
class SyncNotifier extends Notifier<bool> {
  /// The running sync, until it ends.
  Future<void>? _running;

  /// Asked for while one was running, so one more follows it.
  bool _again = false;

  /// What was on this device when [uid]'s last sync reached the account, until
  /// its result is saved here too. If that fails, only a change from this syncs
  /// before the next sign-in or showing.
  ({String uid, SyncedProgress progress})? _sent;

  /// The history rows [uid]'s account had after its last history sync. A row
  /// from a device whose clock is ahead looks newer than that sync.
  ({String uid, Set<String> ids})? _sentRows;

  /// Counts how often this browser was cleared. A reply to a sync from before
  /// that must not touch what came after, even for the same reader.
  int _clears = 0;

  /// While the account is being deleted. Nothing is sent.
  bool _stopped = false;

  /// Whether a sync was asked for while [_stopped].
  bool _skipped = false;

  Timer? _changeTimer;
  Timer? _shownTimer;

  @override
  bool build() {
    ref.onDispose(() {
      _changeTimer?.cancel();
      _shownTimer?.cancel();
      _shownTimer = null;
    });
    if (ref.watch(_accountProvider) == null) return false;
    for (final provider in <ProviderListenable<Object?>>[
      statsProvider,
      settingsProvider,
      bigStoryProvider,
      disciplineProvider,
      quizResultsProvider,
    ]) {
      ref.listen(provider, (_, _) => _syncSoon());
    }
    // A row almost always comes with one of those changes, which sends it. One
    // that comes alone goes with the next sync.
    ref.listen(ledgerProvider, (_, _) => unawaited(_showChange()));
    final lifecycle = AppLifecycleListener(onShow: _shown);
    ref.onDispose(lifecycle.dispose);
    // Deferred: a provider can't be changed while another is building.
    scheduleMicrotask(_sync);
    return _allSaved();
  }

  /// Sends what the account doesn't have yet, without the usual delay. Returns
  /// [everythingSaved]. Never throws.
  Future<bool> saveToAccount() async {
    _changeTimer?.cancel();
    if (_running case final running?) await running;
    if (!ref.mounted) return false;
    // A history sync can fail when the progress sync didn't.
    await _sync(onlyIfChanged: _allSaved());
    return ref.mounted && everythingSaved;
  }

  /// Whether the account has everything on this device, reading history
  /// included. For a reader who is signed out here, that is whether their last
  /// sync covered it.
  bool get everythingSaved =>
      !ref.read(pendingSavesProvider).any &&
      _hasAll(
        ref.read(_accountProvider) ??
            ref.read(localStoreServiceProvider).readSyncState()?.uid,
      );

  /// Call when a sign-out clears this browser.
  void forget() {
    _clears++;
    _sent = null;
    _sentRows = null;
  }

  /// Runs [delete], which deletes [uid]'s account, once no sync is running, and
  /// starts none until it ends. If the reader is still signed in after it, the
  /// next sync finds out whether the account can still be used.
  Future<T> whileStopped<T>(String uid, Future<T> Function() delete) async {
    _stopped = true;
    _skipped = false;
    try {
      if (_running case final running?) await running;
      final store = ref.read(localStoreServiceProvider);
      final saved = store.readSyncState();
      if (saved != null && saved.uid == uid) {
        await store.writeSyncState(
          SyncState(uid: uid, base: saved.base, recordMayBeGone: true),
        );
      }
      _sentRows = null;
      return await delete();
    } finally {
      _stopped = false;
      if (ref.mounted) {
        ref.invalidate(unfinishedDeleteProvider);
        state = _allSaved();
        // Something read meanwhile, by a reader whose account is still here.
        if (_skipped && ref.read(_accountProvider) == uid) _syncSoon();
      }
    }
  }

  /// What this device and [uid]'s account both held after their last sync, or
  /// null if they never synced.
  SyncedProgress? _lastSynced(String uid) {
    if (_sent case final sent? when sent.uid == uid) return sent.progress;
    final saved = ref.read(localStoreServiceProvider).readSyncState();
    return saved?.uid == uid ? saved?.base : null;
  }

  bool _allSaved() => _hasAll(ref.read(_accountProvider));

  bool _recordMayBeGone(String uid) {
    final saved = ref.read(localStoreServiceProvider).readSyncState();
    return saved != null && saved.uid == uid && saved.recordMayBeGone;
  }

  bool _hasAll(String? uid) {
    if (uid != null && _recordMayBeGone(uid)) return false;
    final last = uid == null ? null : _lastSynced(uid);
    return last != null && _savedProgress().sameAs(last) && _hasHistory(uid!);
  }

  /// Whether [uid]'s account has every history row on this device.
  bool _hasHistory(String uid) {
    final store = ref.read(localStoreServiceProvider);
    final saved = store.readSyncState();
    final syncedAt = saved?.uid == uid ? saved?.historySyncedAt : null;
    // One in the future can't be right, as in [_monthsToSend].
    final since = syncedAt?.isAfter(ref.read(streakClockProvider)()) ?? true
        ? null
        : syncedAt;
    final sent = _sentRows?.uid == uid ? _sentRows?.ids : null;
    return store.readLedgerEntries().every(
      (entry) =>
          (sent?.contains(entry.id) ?? false) ||
          (since != null && entry.recordedAt.isBefore(since)),
    );
  }

  Future<void> _showChange() async {
    // A setting changes on screen just before its save starts.
    await Future<void>.value();
    if (!ref.mounted) return;
    final saves = ref.read(pendingSavesProvider);
    while (saves.any) {
      await saves.idle;
    }
    if (ref.mounted) state = _allSaved();
  }

  void _syncSoon() {
    unawaited(_showChange());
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
  ///
  /// Ends when the running one does.
  Future<void> _sync({bool onlyIfChanged = false}) {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _syncUntilDone(onlyIfChanged: onlyIfChanged);
  }

  Future<void> _syncUntilDone({required bool onlyIfChanged}) async {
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
      _running = null;
      if (ref.mounted) state = _allSaved();
    }
  }

  /// Returns whether to go again at once, because progress changed meanwhile.
  Future<bool> _syncOnce({required bool onlyIfChanged}) async {
    final store = ref.read(localStoreServiceProvider);
    final saves = ref.read(pendingSavesProvider);
    final uid = ref.read(_accountProvider);
    if (uid == null) return false;
    if (_stopped) {
      _skipped = true;
      return false;
    }
    // Whose progress this is, kept before anything is sent: they can sign out
    // before their first sync is saved here.
    final owner = store.readSyncState();
    if (owner == null) {
      await store.writeSyncState(SyncState(uid: uid));
    } else if (owner.uid != uid &&
        (owner.historySyncedAt ?? owner.historyReadTo) != null) {
      // Their history is about to be cleared. If only that much is saved and
      // they come back, all of it has to be read again.
      await store.writeSyncState(
        SyncState(
          uid: owner.uid,
          base: owner.base,
          recordMayBeGone: owner.recordMayBeGone,
        ),
      );
    }

    final clears = _clears;
    bool signedIn() =>
        ref.mounted &&
        !_stopped &&
        _clears == clears &&
        ref.read(_accountProvider) == uid;

    // Never from a half saved change. A quiz result is saved before its XP is
    // paid, and a merge that saw only the result would pay that XP too.
    while (saves.any) {
      await saves.idle;
    }
    if (!signedIn()) return false;
    final local = _savedProgress();
    final saved = store.readSyncState();
    final isTheirs = saved?.uid == uid;
    final last = _lastSynced(uid);
    if (onlyIfChanged &&
        last != null &&
        local.sameAs(last) &&
        !_recordMayBeGone(uid)) {
      return false;
    }

    final synced = await ref
        .read(progressSyncServiceProvider)
        .sync(
          uid: uid,
          // Another reader's progress is replaced, never merged or sent.
          local: isTheirs ? local : const SyncedProgress(),
          base: isTheirs ? last : null,
          today: ref.read(streakClockProvider)(),
          onNoRecord: () async {
            // Saved before the record is, so a sync that is cut off in between
            // still sends every month next time.
            if (!isTheirs || !signedIn()) return;
            _sentRows = null;
            await store.writeSyncState(
              SyncState(
                uid: uid,
                base: saved?.base,
                recordMayBeGone: saved?.recordMayBeGone ?? false,
              ),
            );
          },
          onDeleteStarted: () async {
            if (!signedIn()) return;
            if (isTheirs) {
              await store.writeSyncState(
                SyncState(uid: uid, base: saved?.base, recordMayBeGone: true),
              );
            }
            if (signedIn()) {
              ref.read(unfinishedDeleteProvider.notifier).found(uid);
            }
          },
        );
    if (synced == null || _clears != clears) return false;
    _sent = (uid: uid, progress: local);

    // Nothing is awaited between this and the writes in [_save].
    while (saves.any) {
      await saves.idle;
    }
    if (!signedIn()) return false;
    if (!_savedProgress().sameAs(local)) return true;

    // Progress first, state last: a crash in between only repeats the merge.
    if (await _save(synced, over: local, isTheirs: isTheirs) &&
        _clears == clears) {
      // Read again: a new record drops both times.
      final latest = isTheirs ? store.readSyncState() : null;
      final state = SyncState(
        uid: uid,
        base: synced,
        historySyncedAt: latest?.historySyncedAt,
        historyReadTo: latest?.historyReadTo,
      );
      await store.writeSyncState(state);
      _sent = null;
      if (ref.mounted) ref.invalidate(unfinishedDeleteProvider);
      if (signedIn()) await _syncHistory(state, signedIn: signedIn);
    }
    return false;
  }

  /// Syncs the reading history of [state]'s reader, whose rows are the only
  /// ones here by now. Never throws: their progress is already synced.
  Future<void> _syncHistory(
    SyncState state, {
    required bool Function() signedIn,
  }) async {
    final store = ref.read(localStoreServiceProvider);
    // Before the rows are read, so one recorded meanwhile goes next time.
    final now = ref.read(streakClockProvider)();
    try {
      final local = store.readLedgerEntries();
      final synced = await ref
          .read(progressSyncServiceProvider)
          .syncHistory(
            uid: state.uid,
            local: local,
            readTo: state.historyReadTo,
            months: _monthsToSend(
              local,
              since: state.historySyncedAt,
              now: now,
            ),
          );
      if (synced == null || !signedIn()) return;
      final found = synced.found;
      _sentRows = (
        uid: state.uid,
        ids: {for (final entry in local.followedBy(found)) entry.id},
      );
      if (found.isNotEmpty) {
        // In memory at once, so the provider reads them with any row recorded
        // meanwhile.
        final writes = [
          for (final entry in found) store.writeLedgerEntry(entry),
        ];
        ref.invalidate(ledgerProvider);
        try {
          await Future.wait(writes);
        } on Object {
          // The store has dropped what it couldn't save.
          if (ref.mounted) ref.invalidate(ledgerProvider);
          rethrow;
        }
        if (!signedIn()) return;
      }
      await store.writeSyncState(
        SyncState(
          uid: state.uid,
          base: state.base,
          historySyncedAt: now,
          historyReadTo: synced.readTo,
        ),
      );
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }

  /// This month, last month, and those with a row recorded [since] the last
  /// history sync. Null for all of them: on a first sync, or when the time of
  /// the last one can't be right.
  static Set<String>? _monthsToSend(
    List<LedgerEntry> local, {
    required DateTime? since,
    required DateTime now,
  }) {
    if (since == null || since.isAfter(now)) return null;
    final lastMonth = DateTime(now.year, now.month - 1);
    return {
      for (final day in [now, lastMonth]) DateUtils.isoDay(day).substring(0, 7),
      for (final entry in local)
        if (!entry.recordedAt.isBefore(since)) entry.month,
    };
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
  /// whether all of it is saved. [isTheirs] is false when [over] and the
  /// reading history here are another reader's: a save that only partly works
  /// then belongs to neither.
  ///
  /// Nothing is awaited until every write has started and its provider will
  /// read the new value. A chapter or quiz finished during the writes then
  /// builds on the merged progress, not over it.
  Future<bool> _save(
    SyncedProgress synced, {
    required SyncedProgress over,
    required bool isTheirs,
  }) async {
    final store = ref.read(localStoreServiceProvider);
    final writes = <Future<void>>[
      if (!isTheirs) store.writeSyncState(SyncState.mixed),
    ];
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
    if (!isTheirs) {
      writes.add(store.clearLedger());
      changed.add(ledgerProvider);
    }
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

final syncProvider = NotifierProvider<SyncNotifier, bool>(SyncNotifier.new);
