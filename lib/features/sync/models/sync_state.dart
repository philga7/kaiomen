import '../../../core/utils/saved_values.dart';
import 'synced_progress.dart';

/// Whose progress is on this device, and what the device and that account both
/// held after their last sync. One per browser.
class SyncState {
  const SyncState({
    required this.uid,
    this.base,
    this.historySyncedAt,
    this.historyReadTo,
    this.recordMayBeGone = false,
  });

  /// This device may hold parts of two readers' progress, because one's is
  /// replacing the other's. It matches no account, so whoever signs in next
  /// gets their own progress and nothing here is merged into it.
  static const mixed = SyncState(uid: '-');

  /// Like [mixed], while a sign-out clears this device.
  static const clearing = SyncState(uid: '--');

  /// Null when [value] is missing or damaged, which counts as never synced.
  static SyncState? fromSaved(Object? value) {
    final map = savedMap(value);
    final uid = savedString(map['uid']);
    final base = map['base'];
    if (uid == null || uid.isEmpty || base is! Map?) return null;
    return SyncState(
      uid: uid,
      base: base == null ? null : SyncedProgress.fromMap(savedFields(base)),
      historySyncedAt: _savedTime(map['history_synced_at']),
      historyReadTo: _savedTime(map['history_read_to']),
      recordMayBeGone: map['record_may_be_gone'] == true,
    );
  }

  static DateTime? _savedTime(Object? value) =>
      value is DateTime ? value : null;

  final String uid;

  /// Null until their first sync is saved here. Holds only the settings in
  /// [SyncedProgress.settingsKeys] once saved.
  final SyncedProgress? base;

  /// When their reading history last synced, by this device's clock. Null until
  /// all of it has.
  final DateTime? historySyncedAt;

  /// The server time their account's reading history has been read up to. Null
  /// until any of it has.
  final DateTime? historyReadTo;

  /// Whether a delete of the account was begun and not finished, so [base] may
  /// no longer be there. Until the next sync saved here, which never comes once
  /// the server has the delete's marker.
  final bool recordMayBeGone;

  Map<String, dynamic> toMap() => {
    'uid': uid,
    if (base case final base?) 'base': base.toMap(),
    'history_synced_at': ?historySyncedAt,
    'history_read_to': ?historyReadTo,
    if (recordMayBeGone) 'record_may_be_gone': true,
  };
}
