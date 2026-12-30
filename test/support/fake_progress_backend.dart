import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kindling/core/services/progress_sync_service.dart';

/// [ProgressBackend] without Firestore. Keeps each account's record in
/// [records] and stamps a saved one with [serverTime], as the server does.
class FakeProgressBackend implements ProgressBackend {
  FakeProgressBackend({required this.serverTime});

  DateTime serverTime;
  final records = <String, Map<String, dynamic>>{};

  /// Runs before each update. Throw or hang here to fail one.
  Future<void> Function()? onUpdate;

  /// Runs between reading and saving. When it returns true the transaction
  /// starts over, as Firestore's does when another device saved first.
  bool Function()? onConflict;

  int updates = 0;
  int writes = 0;

  /// Each account's reading history, by month.
  final months = <String, Map<String, Map<String, dynamic>>>{};

  /// Runs before each reading-history call. Throw or hang here to fail one.
  Future<void> Function()? onHistory;

  /// Reading-history calls: `all` or `changed` for a read, or the month
  /// updated.
  final historyCalls = <String>[];
  int historyWrites = 0;

  bool isMarked(String uid) => isDeleteMarker(records[uid]);

  /// Runs before each delete, with `history` or `record`. Throw or hang here to
  /// fail one.
  Future<void> Function(String what)? onDelete;

  @override
  Future<void> deleteMonths(
    String uid,
    Iterable<String> months, {
    required bool Function() mayDelete,
  }) async {
    await onDelete?.call('history');
    if (mayDelete()) months.toList().forEach(this.months[uid]!.remove);
  }

  @override
  Future<void> markDeleted(
    String uid, {
    required bool Function() mayDelete,
  }) async {
    await onDelete?.call('record');
    if (mayDelete() && !isMarked(uid)) {
      records[uid] = {'deleted_at': Timestamp.fromDate(serverTime)};
    }
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readMonths(
    String uid, {
    DateTime? changedSince,
  }) async {
    historyCalls.add(changedSince == null ? 'all' : 'changed');
    await onHistory?.call();
    return {
      for (final MapEntry(key: month, value: saved) in {
        ...?months[uid],
      }.entries)
        if (changedSince == null ||
            !((saved['updated_at'] as Timestamp?)?.toDate().isBefore(
                  changedSince,
                ) ??
                true))
          month: saved,
    };
  }

  @override
  Future<void> updateMonth(
    String uid,
    String month,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) async {
    historyCalls.add(month);
    await onHistory?.call();
    if (!records.containsKey(uid) || isMarked(uid)) {
      throw StateError('no record');
    }
    Map<String, dynamic>? saved;
    do {
      saved = change(months[uid]?[month]);
    } while (onConflict?.call() ?? false);
    if (saved == null) return;
    historyWrites++;
    (months[uid] ??= {})[month] = _stamped(saved);
  }

  Map<String, dynamic> _stamped(Map<String, dynamic> saved) => {
    ...saved,
    if (saved['updated_at'] is FieldValue)
      'updated_at': Timestamp.fromDate(serverTime),
  };

  @override
  Future<void> update(
    String uid,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) async {
    updates++;
    await onUpdate?.call();
    Map<String, dynamic>? saved;
    do {
      saved = change(records[uid]);
    } while (onConflict?.call() ?? false);
    if (saved == null) return;
    // As firestore.rules does.
    if (isMarked(uid)) throw StateError('permission-denied');
    writes++;
    records[uid] = _stamped(saved);
  }
}
