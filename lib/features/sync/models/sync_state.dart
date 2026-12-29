import '../../../core/utils/saved_values.dart';
import 'synced_progress.dart';

/// Whose progress is on this device, and what the device and that account both
/// held after their last sync. One per browser.
class SyncState {
  const SyncState({required this.uid, this.base});

  /// This device holds parts of two readers' progress, or part of one's. It
  /// matches no account, so whoever signs in next gets their own progress and
  /// nothing here is merged into it.
  static const mixed = SyncState(uid: '-');

  /// Null when [value] is missing or damaged, which counts as never synced.
  static SyncState? fromSaved(Object? value) {
    final map = savedMap(value);
    final uid = savedString(map['uid']);
    final base = map['base'];
    if (uid == null || uid.isEmpty || base is! Map?) return null;
    return SyncState(
      uid: uid,
      base: base == null ? null : SyncedProgress.fromMap(savedFields(base)),
    );
  }

  final String uid;

  /// Null until their first sync is saved here. Holds only the settings in
  /// [SyncedProgress.settingsKeys] once saved.
  final SyncedProgress? base;

  Map<String, dynamic> toMap() => {
    'uid': uid,
    if (base case final base?) 'base': base.toMap(),
  };
}
