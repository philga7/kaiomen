import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/ledger/models/ledger_entry.dart';
import '../../features/sync/models/merge_progress.dart';
import '../../features/sync/models/synced_progress.dart';
import '../utils/date_utils.dart';
import '../utils/saved_values.dart';
import 'auth_service.dart';
import 'firebase_ready.dart';

/// The shape of the saved record. Raise it, here and in `firestore.rules`, when
/// an older app could damage the new shape.
const _schema = 1;

const _deletedAt = 'deleted_at';

/// Whether [record] is what a delete leaves in place of an account's record.
/// `firestore.rules` never lets it change or go, so no device can save anything
/// to that account again.
bool isDeleteMarker(Map<String, dynamic>? record) =>
    record?.containsKey(_deletedAt) ?? false;

/// The Firestore calls, so tests can replace them. Use only once Firebase is
/// ready.
abstract interface class ProgressBackend {
  /// In one transaction: reads the account's record (null if there is none),
  /// saves what [change] returns, or nothing when it returns null. [change]
  /// runs again when another device saves at the same time.
  Future<void> update(
    String uid,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  );

  /// The months of the account's reading history, by their `YYYY-MM` names:
  /// those saved at or after [changedSince] in server time, or all of them.
  Future<Map<String, Map<String, dynamic>>> readMonths(
    String uid, {
    DateTime? changedSince,
  });

  /// [update] for one [month] of the reading history. Throws, and saves
  /// nothing, when the account has no record or it [isDeleteMarker].
  Future<void> updateMonth(
    String uid,
    String month,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  );

  /// Deletes [months] of the reading history together. [mayDelete] is asked
  /// right before each try, and false deletes nothing.
  Future<void> deleteMonths(
    String uid,
    Iterable<String> months, {
    required bool Function() mayDelete,
  });

  /// Replaces the account's record with a marker holding only the time, unless
  /// one is there. [mayDelete] is asked as in [deleteMonths].
  Future<void> markDeleted(String uid, {required bool Function() mayDelete});
}

/// Firestore's own offline storage stays off, its default on web: Hive is the
/// offline copy.
class FirestoreProgressBackend implements ProgressBackend {
  const FirestoreProgressBackend();

  @override
  Future<void> update(
    String uid,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) => _update(_account(uid), change);

  @override
  Future<Map<String, Map<String, dynamic>>> readMonths(
    String uid, {
    DateTime? changedSince,
  }) async {
    Query<Map<String, dynamic>> query = _history(uid);
    if (changedSince != null) {
      query = query.where(
        'updated_at',
        isGreaterThanOrEqualTo: Timestamp.fromDate(changedSince),
      );
    }
    // From the server: without a connection the default is an empty answer.
    final months = await query.get(const GetOptions(source: Source.server));
    return {for (final month in months.docs) month.id: month.data()};
  }

  @override
  Future<void> updateMonth(
    String uid,
    String month,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) async {
    var hasRecord = true;
    await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
      // Read in the same transaction, so this can't be saved once another
      // device has deleted the record.
      final record = await transaction.get(_account(uid));
      hasRecord = record.exists && !isDeleteMarker(record.data());
      if (hasRecord) {
        await _change(transaction, _history(uid).doc(month), change);
      }
    });
    if (!hasRecord) throw StateError('The account has no record');
  }

  @override
  Future<void> deleteMonths(
    String uid,
    Iterable<String> months, {
    required bool Function() mayDelete,
  }) => FirebaseFirestore.instance.runTransaction<void>((transaction) async {
    // In a transaction, which fails without a connection. A plain delete would
    // wait, and then run long after the reader was told that it failed.
    if (!mayDelete()) return;
    for (final month in months) {
      transaction.delete(_history(uid).doc(month));
    }
  });

  @override
  Future<void> markDeleted(String uid, {required bool Function() mayDelete}) =>
      _update(
        _account(uid),
        (remote) => isDeleteMarker(remote) || !mayDelete()
            ? null
            : {_deletedAt: FieldValue.serverTimestamp()},
      );

  // Looked up on each use: it throws until Firebase has started.
  DocumentReference<Map<String, dynamic>> _account(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _history(String uid) =>
      _account(uid).collection('ledger');

  Future<void> _update(
    DocumentReference<Map<String, dynamic>> record,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) => FirebaseFirestore.instance.runTransaction<void>(
    (transaction) => _change(transaction, record, change),
  );

  static Future<void> _change(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> record,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) async {
    final saved = change((await transaction.get(record)).data());
    if (saved != null) transaction.set(record, saved);
  }
}

/// What a history sync found in the account and not here, and the server time
/// it has read the account up to.
typedef HistorySync = ({List<LedgerEntry> found, DateTime? readTo});

/// Loads and saves the progress an account keeps on the server.
class ProgressSyncService {
  /// [refreshSignIn] is [AuthService.refreshSignIn].
  ProgressSyncService({
    required Future<void> ready,
    required ProgressBackend backend,
    required Future<void> Function(String uid) refreshSignIn,
    Duration timeout = const Duration(seconds: 15),
  }) : _ready = ready,
       _backend = backend,
       _refreshSignIn = refreshSignIn,
       _timeout = timeout;

  final Future<void> _ready;
  final ProgressBackend _backend;
  final Future<void> Function(String uid) _refreshSignIn;
  final Duration _timeout;

  /// The merged progress, now saved on the server, or null if it could not
  /// sync. Never throws. Does not touch local progress.
  ///
  /// [base] is what this device and the account both held after their last
  /// sync, or null if they never synced. [today] is this device's date.
  /// [onNoRecord] runs before a missing record is created: the account then
  /// holds nothing this device sent it earlier, reading history included.
  /// [onDeleteStarted] runs when a delete of the account began and its user is
  /// still there. Nothing can be saved to it then, only the delete finished.
  Future<SyncedProgress?> sync({
    required String uid,
    required SyncedProgress local,
    required SyncedProgress? base,
    required DateTime today,
    Future<void> Function()? onNoRecord,
    Future<void> Function()? onDeleteStarted,
  }) async {
    var expired = false;
    var isMarked = false;
    SyncedProgress? result;

    /// Returns whether it stopped because the account's record is gone.
    Future<bool> update({required bool mayCreate}) async {
      var missing = false;
      await _backend.update(uid, (remote) {
        // This can run more than once. Only the last run counts.
        missing = false;
        isMarked = false;
        result = null;
        // The caller already has its null.
        if (expired) return null;
        if (remote == null) {
          if (!mayCreate) {
            missing = true;
            return null;
          }
          result = local;
          return _record(local);
        }
        if (isDeleteMarker(remote)) {
          isMarked = true;
          return null;
        }
        if ((savedInt(remote['schema']) ?? _schema) > _schema) return null;
        final account = SyncedProgress.fromMap(remote);
        if (_clockIsBehind(account, remote['updated_at'], today)) return null;
        final merged = mergeProgress(
          local: local,
          remote: account,
          base: base,
          today: today,
        );
        result = merged;
        return merged.sameAs(account) ? null : _record(merged);
      });
      return missing;
    }

    Future<void> reportMarker() async {
      // Signs this device out if the user is gone too.
      await _refreshSignIn(uid);
      if (!expired) await onDeleteStarted?.call();
    }

    Future<void> attempt() async {
      await _ready;
      if (expired) return;
      final missing = await update(mayCreate: false);
      if (expired) return;
      if (isMarked) return reportMarker();
      if (!missing) return;
      // The account is new, or it was deleted on another device. The sign-in
      // here still works for up to an hour after that and would bring the data
      // back. A deleted account can't get a new one.
      await _refreshSignIn(uid);
      if (expired) return;
      await onNoRecord?.call();
      if (expired) return;
      await update(mayCreate: true);
      if (isMarked && !expired) await reportMarker();
    }

    try {
      await attempt().timeout(_timeout);
      return result;
    } on Object catch (error) {
      expired = true;
      debugPrint('Progress sync failed: ${firebaseErrorCode(error)}');
      return null;
    }
  }

  /// Adds the entries of [local] that the account lacks to it, and returns the
  /// account's entries that [local] lacks, or null if it could not sync. Never
  /// throws. Does not touch local history. Entries are only ever added.
  ///
  /// Reads the months any device changed since [readTo], the value from the
  /// last history sync, or all of them when it is null. Sends the entries of
  /// [months] (`YYYY-MM`), or of every month when it is null. Call it right
  /// after [sync] reached the account, which checks that the account still
  /// exists.
  Future<HistorySync?> syncHistory({
    required String uid,
    required List<LedgerEntry> local,
    required Set<String>? months,
    required DateTime? readTo,
  }) async {
    var expired = false;
    final localIds = {for (final entry in local) entry.id};
    final localByMonth = <String, List<LedgerEntry>>{};
    for (final entry in local) {
      if (!_canSync(entry)) continue;
      localByMonth.putIfAbsent(entry.month, () => []).add(entry);
    }
    // By month, so a transaction that runs again replaces what it found.
    final found = <String, List<LedgerEntry>>{};

    /// Notes what the account has, and returns the month with what it lacks,
    /// or null when it lacks nothing.
    Map<String, dynamic>? merge(String month, Map<String, dynamic>? remote) {
      final saved = remote == null ? const {} : remote['entries'];
      // Unreadable, so it can't be added to without losing what is there.
      if (saved is! Map) return null;
      found[month] = [
        for (final MapEntry(:key, :value) in saved.entries)
          if (!localIds.contains(key)) ?_entry(value, id: key, month: month),
      ];
      final missing = {
        for (final entry in localByMonth[month] ?? const <LedgerEntry>[])
          if (!saved.containsKey(entry.id)) entry.id: entry.toMap(),
      };
      if (missing.isEmpty) return null;
      return {
        'entries': {...savedFields(saved), ...missing},
        'updated_at': FieldValue.serverTimestamp(),
      };
    }

    var newReadTo = readTo;

    Future<void> attempt() async {
      await _ready;
      if (expired) return;
      final account = await _backend.readMonths(
        uid,
        changedSince: readTo?.subtract(_readOverlap),
      );
      if (expired) return;
      for (final month in account.values) {
        final changed = month['updated_at'];
        if (changed is! Timestamp) continue;
        final at = changed.toDate();
        if (newReadTo?.isBefore(at) ?? true) newReadTo = at;
      }
      final toUpdate = {
        for (final month in {...account.keys, ...months ?? localByMonth.keys})
          // A month that wasn't read has to be, unless all of them were.
          if (merge(month, account[month]) != null ||
              readTo != null && !account.containsKey(month))
            month,
      };
      await Future.wait([
        for (final month in toUpdate)
          _backend.updateMonth(
            uid,
            month,
            // The caller already has its null.
            (remote) => expired ? null : merge(month, remote),
          ),
      ]);
    }

    try {
      await attempt().timeout(_timeout);
      return (
        found: [for (final entries in found.values) ...entries],
        readTo: newReadTo,
      );
    } on Object catch (error) {
      expired = true;
      debugPrint('History sync failed: ${firebaseErrorCode(error)}');
      return null;
    }
  }

  /// Deletes everything the server keeps for [uid], and leaves a marker that
  /// stops every device from saving there again. Returns whether it is all
  /// gone. Never throws, and can be run again after a failure.
  Future<bool> deleteAccountData(String uid) async {
    var expired = false;
    // The caller already has its false, and may be syncing again.
    bool mayDelete() => !expired;

    Future<void> attempt() async {
      await _ready;
      if (expired) return;
      // First, so no month can be added after they are read.
      await _backend.markDeleted(uid, mayDelete: mayDelete);
      if (expired) return;
      final months = await _backend.readMonths(uid);
      if (expired || months.isEmpty) return;
      await _backend.deleteMonths(uid, months.keys, mayDelete: mayDelete);
    }

    try {
      await attempt().timeout(_timeout);
      return true;
    } on Object catch (error) {
      expired = true;
      debugPrint('Deleting the data failed: ${firebaseErrorCode(error)}');
      return false;
    }
  }

  /// Two devices saving at once can finish in either order, so each read goes
  /// back a little further than the last one reached.
  static const _readOverlap = Duration(minutes: 1);

  /// Whether [entry] has the id and month to save it under.
  static bool _canSync(LedgerEntry entry) =>
      entry.id.isNotEmpty && entry.isReadable;

  /// Null when [saved] is damaged or a newer app's: it stays in the account and
  /// is left out here.
  static LedgerEntry? _entry(
    Object? saved, {
    required Object? id,
    required String month,
  }) {
    final entry = LedgerEntry.fromMap(savedFields(savedMap(saved)));
    return _canSync(entry) && entry.id == id && entry.month == month
        ? entry
        : null;
  }

  static Map<String, dynamic> _record(SyncedProgress progress) => {
    'schema': _schema,
    'updated_at': FieldValue.serverTimestamp(),
    ...progress.toMap(),
  };

  /// Whether the record shows that this device's clock is days behind: the
  /// server stamped it days after [today], or found a last-read day fine that is
  /// too far ahead here. Merging would drop a good streak as bad data, on this
  /// device or on the account.
  static bool _clockIsBehind(
    SyncedProgress account,
    Object? updatedAt,
    DateTime today,
  ) {
    if (updatedAt is! Timestamp) return false;
    final stamped = updatedAt.toDate();
    bool tooFar(DateTime day, {required DateTime from}) =>
        DateUtils.calendarDaysBetween(from, day) > maxLastReadSkewDays;
    if (tooFar(stamped, from: today)) return true;
    final lastRead = DateTime.tryParse(account.stats.lastReadDate ?? '');
    return lastRead != null &&
        tooFar(lastRead, from: today) &&
        !tooFar(lastRead, from: stamped);
  }
}

final progressBackendProvider = Provider<ProgressBackend>(
  (ref) => const FirestoreProgressBackend(),
);

final progressSyncServiceProvider = Provider<ProgressSyncService>(
  (ref) => ProgressSyncService(
    ready: ref.watch(firebaseReadyProvider),
    backend: ref.watch(progressBackendProvider),
    refreshSignIn: ref.watch(authServiceProvider).refreshSignIn,
  ),
);
