import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/sync/models/merge_progress.dart';
import '../../features/sync/models/synced_progress.dart';
import '../utils/date_utils.dart';
import '../utils/saved_values.dart';
import 'auth_service.dart';
import 'firebase_ready.dart';

/// The shape of the saved record. Raise it, here and in `firestore.rules`, when
/// an older app could damage the new shape.
const _schema = 1;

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
}

/// Firestore's own offline storage stays off, its default on web: Hive is the
/// offline copy.
class FirestoreProgressBackend implements ProgressBackend {
  const FirestoreProgressBackend();

  @override
  Future<void> update(
    String uid,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) {
    // Looked up on each use: it throws until Firebase has started.
    final firestore = FirebaseFirestore.instance;
    final record = firestore.collection('users').doc(uid);
    return firestore.runTransaction<void>((transaction) async {
      final saved = change((await transaction.get(record)).data());
      if (saved != null) transaction.set(record, saved);
    });
  }
}

/// Loads and saves the progress an account keeps on the server.
class ProgressSyncService {
  /// [refreshSignIn] is [AuthBackend.refreshSignIn].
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
  Future<SyncedProgress?> sync({
    required String uid,
    required SyncedProgress local,
    required SyncedProgress? base,
    required DateTime today,
  }) async {
    var expired = false;
    SyncedProgress? result;

    /// Returns whether it stopped because the account's record is gone.
    Future<bool> update({required bool mayCreate}) async {
      var missing = false;
      await _backend.update(uid, (remote) {
        // This can run more than once. Only the last run counts.
        missing = false;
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
        return _same(merged.toMap(), account.toMap()) ? null : _record(merged);
      });
      return missing;
    }

    Future<void> attempt() async {
      await _ready;
      if (expired) return;
      if (!await update(mayCreate: base == null) || expired) return;
      // It synced before, so the account may have been deleted on another
      // device. The sign-in here still works for up to an hour after that and
      // would bring the data back. A deleted account can't get a new one.
      await _refreshSignIn(uid);
      if (expired) return;
      await update(mayCreate: true);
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

  /// Deep equality. The server returns map keys in its own order.
  static bool _same(Object? a, Object? b) => switch ((a, b)) {
    (final Map<Object?, Object?> a, final Map<Object?, Object?> b) =>
      a.length == b.length &&
          a.keys.every((key) => b.containsKey(key) && _same(a[key], b[key])),
    (final List<Object?> a, final List<Object?> b) => listEquals(a, b),
    _ => a == b,
  };
}

final progressBackendProvider = Provider<ProgressBackend>(
  (ref) => const FirestoreProgressBackend(),
);

final progressSyncServiceProvider = Provider<ProgressSyncService>(
  (ref) => ProgressSyncService(
    ready: ref.watch(firebaseReadyProvider),
    backend: ref.watch(progressBackendProvider),
    refreshSignIn: ref.watch(authBackendProvider).refreshSignIn,
  ),
);
