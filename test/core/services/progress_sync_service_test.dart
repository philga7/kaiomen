import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/progress_sync_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/sync/models/synced_progress.dart';

import '../../support/fake_progress_backend.dart';

const _uid = 'reader';
final _today = DateTime(2026, 12, 28, 9);

SyncedProgress _progress({
  int streak = 3,
  String? lastRead = '2026-12-28',
  List<String> chapters = const ['Mark_1'],
}) => SyncedProgress(
  stats: UserStats(
    streakCount: streak,
    longestStreak: streak,
    lastReadDate: lastRead,
  ),
  bigStory: const BigStoryProgress(
    currentStoryIndex: 2,
    completedStories: [0, 1],
    quizScores: {0: 2, 1: 1},
  ),
  discipline: DisciplineProgress(
    currentBook: 'Mark',
    currentChapter: 2,
    completedChapters: chapters,
  ),
);

Map<String, dynamic> _record(
  SyncedProgress progress, {
  int schema = 1,
  DateTime? updatedAt,
}) => {
  'schema': schema,
  'updated_at': Timestamp.fromDate(updatedAt ?? _today),
  ...progress.toMap(),
};

/// The same map with every key in the opposite order.
Object? _reversed(Object? value) => value is Map
    ? <String, dynamic>{
        for (final entry in value.entries.toList().reversed)
          entry.key as String: _reversed(entry.value),
      }
    : value;

void main() {
  late FakeProgressBackend backend;
  late List<String> refreshed;
  Future<void> Function()? onRefresh;

  setUp(() {
    backend = FakeProgressBackend(serverTime: _today);
    refreshed = [];
    onRefresh = null;
  });

  ProgressSyncService service({
    Future<void>? ready,
    Duration timeout = const Duration(seconds: 15),
  }) => ProgressSyncService(
    ready: ready ?? Future.value(),
    backend: backend,
    refreshSignIn: (uid) async {
      refreshed.add(uid);
      await onRefresh?.call();
    },
    timeout: timeout,
  );

  Future<SyncedProgress?> sync(
    SyncedProgress local, {
    SyncedProgress? base,
    DateTime? today,
    ProgressSyncService? using,
  }) => (using ?? service()).sync(
    uid: _uid,
    local: local,
    base: base,
    today: today ?? _today,
  );

  test('no record: saves the local progress', () async {
    final local = _progress();

    final result = await sync(local);

    expect(result?.toMap(), local.toMap());
    expect(backend.records[_uid], _record(local));
    expect(refreshed, isEmpty);
  });

  test('the server sets the time of the save', () async {
    Map<String, dynamic>? sent;
    final service = ProgressSyncService(
      ready: Future.value(),
      backend: _CapturingBackend((saved) => sent = saved),
      refreshSignIn: (_) async {},
    );

    await sync(_progress(), using: service);

    expect(sent?['updated_at'], FieldValue.serverTimestamp());
  });

  test('the same record: writes nothing', () async {
    final local = _progress();
    backend.records[_uid] = _record(local);

    final result = await sync(local, base: local);

    expect(result?.toMap(), local.toMap());
    expect(backend.writes, 0);
  });

  test('key order from the server is not a change', () async {
    final local = _progress();
    backend.records[_uid] = _reversed(_record(local))! as Map<String, dynamic>;

    final result = await sync(local, base: local);

    expect(result, isNotNull);
    expect(backend.writes, 0);
  });

  test('the account is ahead: returns its progress, writes nothing', () async {
    final base = _progress();
    final remote = _progress(chapters: ['Mark_1', 'Mark_2']);
    backend.records[_uid] = _record(remote);

    final result = await sync(base, base: base);

    expect(result?.toMap(), remote.toMap());
    expect(backend.writes, 0);
  });

  test('both changed: returns and saves the merged progress', () async {
    backend.records[_uid] = _record(_progress(chapters: ['Mark_1', 'John_1']));

    final result = await sync(
      _progress(chapters: ['Mark_1', 'Mark_2']),
      base: _progress(),
    );

    expect(result!.discipline.completedChapters, {
      'Mark_1',
      'John_1',
      'Mark_2',
    });
    expect(backend.records[_uid], _record(result));
    expect(backend.writes, 1);
  });

  test('a retried transaction merges the newest record', () async {
    var retried = false;
    backend.onConflict = () {
      if (retried) return false;
      backend.records[_uid] = _record(_progress(chapters: ['John_1']));
      return retried = true;
    };

    final result = await sync(_progress());

    expect(result!.discipline.completedChapters, {'John_1', 'Mark_1'});
    expect(backend.records[_uid], _record(result));
  });

  test('a newer schema is left alone', () async {
    final newer = _record(_progress(streak: 9), schema: 2);
    backend.records[_uid] = newer;

    expect(await sync(_progress()), isNull);
    expect(backend.records[_uid], same(newer));
    expect(backend.writes, 0);
  });

  test('an error gives null and logs only its code', () async {
    final logs = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message);
    addTearDown(() => debugPrint = original);
    backend.onUpdate = () => throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
      message: 'users/reader',
    );

    expect(await sync(_progress()), isNull);
    expect(logs, ['Progress sync failed: permission-denied']);
  });

  group('one timeout covers', () {
    const short = Duration(milliseconds: 20);

    test('Firebase never being ready', () async {
      final never = service(ready: Completer<void>().future, timeout: short);

      expect(await sync(_progress(), using: never), isNull);
      expect(backend.updates, 0);
    });

    test('Firebase being ready too late', () async {
      final ready = Completer<void>();
      final late = service(ready: ready.future, timeout: short);

      expect(await sync(_progress(), using: late), isNull);
      ready.complete();
      await pumpEventQueue();

      expect(backend.updates, 0);
    });

    test('a server that answers too late, which then saves nothing', () async {
      final answer = Completer<void>();
      backend.onUpdate = () => answer.future;

      expect(await sync(_progress(), using: service(timeout: short)), isNull);
      answer.complete();
      await pumpEventQueue();

      expect(backend.records, isEmpty);
    });

    test('a sign-in check that answers too late', () async {
      final answer = Completer<void>();
      onRefresh = () => answer.future;

      expect(
        await sync(
          _progress(),
          base: _progress(),
          using: service(timeout: short),
        ),
        isNull,
      );
      answer.complete();
      await pumpEventQueue();

      expect(backend.records, isEmpty);
    });
  });

  test('Firebase failing to start gives null', () async {
    final failed = service(
      ready: Future<void>.error(StateError('no'))..ignore(),
    );

    expect(await sync(_progress(), using: failed), isNull);
    expect(backend.updates, 0);
  });

  group('no record for an account that synced before', () {
    test('is saved again once the sign-in is confirmed', () async {
      onRefresh = () async => expect(backend.records, isEmpty);
      final local = _progress();

      final result = await sync(local, base: _progress(streak: 2));

      expect(refreshed, [_uid]);
      expect(result?.toMap(), local.toMap());
      expect(backend.records[_uid], _record(local));
    });

    test('is not brought back when the account is gone', () async {
      onRefresh = () => throw FirebaseException(
        plugin: 'firebase_auth',
        code: 'user-token-expired',
      );

      expect(await sync(_progress(), base: _progress()), isNull);
      expect(backend.records, isEmpty);
    });

    test('merges a record that appears meanwhile', () async {
      onRefresh = () async =>
          backend.records[_uid] = _record(_progress(chapters: ['John_1']));

      final result = await sync(_progress(), base: _progress());

      expect(result!.discipline.completedChapters, {'John_1', 'Mark_1'});
    });
  });

  group('a device clock that is days behind', () {
    final behind = DateTime(2026, 12, 18, 9);

    test('skips the sync, so the account keeps its streak', () async {
      final remote = _record(_progress(streak: 30));
      backend.records[_uid] = remote;

      final result = await sync(
        _progress(streak: 1, lastRead: '2026-12-18'),
        today: behind,
      );

      expect(result, isNull);
      expect(backend.records[_uid], same(remote));
    });

    test('skips the sync when this device has the later reading', () async {
      final remote = _record(_progress(streak: 5, lastRead: '2026-12-10'));
      backend.records[_uid] = remote;

      final result = await sync(_progress(streak: 30), today: behind);

      expect(result, isNull);
      expect(backend.records[_uid], same(remote));
    });

    test(
      'still syncs with a record saved before the clock went wrong',
      () async {
        backend.records[_uid] = _record(
          _progress(streak: 30, lastRead: '2026-12-20'),
          updatedAt: DateTime(2026, 12, 20, 9),
        );

        final result = await sync(
          _progress(streak: 1, lastRead: '2026-12-18'),
          today: behind,
        );

        expect(result?.stats.streakCount, 30);
      },
    );

    test('is not blamed for a date the server also finds too far', () async {
      backend.records[_uid] = _record(
        _progress(streak: 30, lastRead: '2027-02-01'),
      );

      final result = await sync(_progress());

      expect(result?.stats.streakCount, 3);
      expect(result?.stats.lastReadDate, '2026-12-28');
    });
  });
}

class _CapturingBackend implements ProgressBackend {
  _CapturingBackend(this._onSave);

  final void Function(Map<String, dynamic>? saved) _onSave;

  @override
  Future<void> update(
    String uid,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) async => _onSave(change(null));
}
