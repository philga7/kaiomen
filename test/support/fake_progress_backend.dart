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
    writes++;
    records[uid] = {
      ...saved,
      if (saved['updated_at'] is FieldValue)
        'updated_at': Timestamp.fromDate(serverTime),
    };
  }
}
