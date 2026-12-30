import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/progress_sync_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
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

  test('a first sync with no record also checks the account exists', () async {
    onRefresh = () => throw FirebaseException(
      plugin: 'firebase_auth',
      code: 'user-token-expired',
    );

    expect(await sync(_progress()), isNull);
    expect(refreshed, [_uid]);
    expect(backend.records, isEmpty);
  });

  group('deleteAccountData', () {
    late List<String> deleted;

    setUp(() {
      deleted = [];
      backend
        ..records[_uid] = _record(_progress())
        ..records['other'] = _record(_progress())
        ..months[_uid] = {
          for (final month in ['2026-11', '2026-12'])
            month: {
              'entries': <String, dynamic>{},
              'updated_at': Timestamp.fromDate(_today),
            },
        }
        ..months['other'] = {'2026-12': {}}
        ..onDelete = (what) async => deleted.add(what);
    });

    test(
      'leaves a marker, then deletes the history, of that account',
      () async {
        expect(await service().deleteAccountData(_uid), isTrue);

        expect(deleted, ['record', 'history']);
        expect(backend.months[_uid], isEmpty);
        expect(backend.records[_uid]!.keys, ['deleted_at']);
        expect(backend.isMarked('other'), isFalse);
        expect(backend.months['other'], hasLength(1));
      },
    );

    test('works when nothing is there', () async {
      backend
        ..records.clear()
        ..months.clear();

      expect(await service().deleteAccountData(_uid), isTrue);
      expect(backend.isMarked(_uid), isTrue);
    });

    test('nothing another device does afterwards brings data back', () async {
      expect(await service().deleteAccountData(_uid), isTrue);
      final marker = backend.records[_uid];

      // Its sign-in still works: the user is deleted after the data.
      expect(await sync(_progress()), isNull);
      final entry = LedgerEntry(
        id: 'x',
        date: '2026-12-28',
        kind: LedgerEntryKind.chapterRead,
        title: 'Mark 1',
        recordedAt: _today,
      );
      expect(
        await service().syncHistory(
          uid: _uid,
          local: [entry],
          months: null,
          readTo: null,
        ),
        isNull,
      );

      expect(backend.records[_uid], same(marker));
      expect(backend.months[_uid], isEmpty);
    });

    test('deletes a month another device saved just before', () async {
      backend.onDelete = (what) async {
        if (what == 'record') backend.months[_uid]!['2026-10'] = {};
      };

      expect(await service().deleteAccountData(_uid), isTrue);
      expect(backend.months[_uid], isEmpty);
    });

    for (final failing in ['history', 'record']) {
      test('stops when $failing can\'t be deleted, then works', () async {
        backend.onDelete = (what) async {
          if (what == failing) throw StateError('offline');
        };

        expect(await service().deleteAccountData(_uid), isFalse);
        expect(backend.isMarked(_uid), failing == 'history');
        expect(backend.months[_uid], hasLength(2));

        backend.onDelete = null;
        expect(await service().deleteAccountData(_uid), isTrue);
        expect(backend.isMarked(_uid), isTrue);
        expect(backend.months[_uid], isEmpty);
      });
    }

    test('one that answers too late deletes nothing more', () async {
      final reply = Completer<void>();
      backend.onDelete = (_) => reply.future;

      expect(
        await service(timeout: Duration.zero).deleteAccountData(_uid),
        isFalse,
      );
      reply.complete();
      await pumpEventQueue();

      expect(backend.months[_uid], hasLength(2));
      expect(backend.isMarked(_uid), isFalse);
    });
  });

  group('an account whose delete has started', () {
    setUp(() {
      backend.records[_uid] = {'deleted_at': Timestamp.fromDate(_today)};
    });

    Future<(SyncedProgress?, int)> syncMarked() async {
      var unfinished = 0;
      final result = await service().sync(
        uid: _uid,
        local: _progress(),
        base: _progress(),
        today: _today,
        onNoRecord: () async => fail('a marker is not a missing record'),
        onDeleteStarted: () async => unfinished++,
      );
      return (result, unfinished);
    }

    test('is not read as an empty one, and says so', () async {
      expect(await syncMarked(), (null, 1));
      expect(refreshed, [_uid]);
      expect(backend.writes, 0);
    });

    test('is found when the delete starts during a first sync', () async {
      final marker = backend.records.remove(_uid)!;
      var unfinished = 0;

      final result = await service().sync(
        uid: _uid,
        local: _progress(),
        base: null,
        today: _today,
        onNoRecord: () async => backend.records[_uid] = marker,
        onDeleteStarted: () async => unfinished++,
      );

      expect(result, isNull);
      expect(unfinished, 1);
      expect(backend.records[_uid], same(marker));
    });

    test('says nothing once the user is gone too', () async {
      onRefresh = () async => throw StateError('user-not-found');

      expect(await syncMarked(), (null, 0));
      expect(backend.writes, 0);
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

  group('reading history', () {
    LedgerEntry entry(String id, String date) => LedgerEntry(
      id: id,
      date: date,
      kind: LedgerEntryKind.chapterRead,
      title: 'Mark 1',
      xp: 0,
      recordedAt: DateTime.parse(date),
    );

    Map<String, dynamic> month(Map<String, Object?> entries) => {
      'entries': entries,
      'updated_at': Timestamp.fromDate(_today),
    };

    Map<String, dynamic> monthOf(List<LedgerEntry> entries) =>
        month({for (final entry in entries) entry.id: entry.toMap()});

    final here = entry('here', '2026-12-28');
    final there = entry('there', '2026-12-27');
    final older = entry('older', '2026-10-02');

    // Reading history is only ever saved next to a record.
    setUp(() => backend.records[_uid] = _record(_progress()));

    Future<List<String>?> syncHistory(
      List<LedgerEntry> local, {
      Set<String>? months,
      DateTime? readTo,
      ProgressSyncService? using,
    }) async {
      final synced = await (using ?? service()).syncHistory(
        uid: _uid,
        local: local,
        months: months,
        readTo: readTo,
      );
      return synced?.found.map((entry) => entry.id).toList();
    }

    test('saves nothing once the account\'s record is deleted', () async {
      backend.onHistory = () async => backend.records.clear();

      expect(await syncHistory([here]), isNull);
      expect(backend.months, isEmpty);
    });

    test('two devices combine, with no duplicates', () async {
      final both = entry('rest-2026-12-20', '2026-12-20');
      backend.months[_uid] = {
        '2026-10': monthOf([older]),
        '2026-12': monthOf([there, both]),
      };

      final found = await syncHistory([here, both]);

      expect(found, unorderedEquals(['there', 'older']));
      expect(backend.months[_uid], {
        '2026-10': monthOf([older]),
        '2026-12': monthOf([there, both, here]),
      });
    });

    test('entries come back as they were saved', () async {
      backend.months[_uid] = {
        '2026-12': monthOf([there]),
      };

      final synced = await service().syncHistory(
        uid: _uid,
        local: const [],
        months: null,
        readTo: null,
      );

      expect(synced!.found.single.toMap(), there.toMap());
      expect(synced.readTo, _today);
    });

    test('a repeat sync writes nothing', () async {
      await syncHistory([here, older]);
      expect(backend.historyWrites, 2);

      expect(await syncHistory([here, older]), isEmpty);
      expect(
        await syncHistory(
          [here, older],
          months: {'2026-10', '2026-12'},
          readTo: _today.add(const Duration(days: 1)),
        ),
        isEmpty,
      );
      expect(backend.historyWrites, 2);
    });

    test(
      'after that, reads what changed and sends the months asked for',
      () async {
        backend.months[_uid] = {
          '2026-10': monthOf([older]),
        };
        final unsent = entry('unsent', '2026-08-01');

        expect(
          await syncHistory(
            [here, unsent],
            months: {'2026-12'},
            readTo: _today.add(const Duration(days: 1)),
          ),
          isEmpty,
        );

        expect(backend.historyCalls, ['changed', '2026-12']);
        expect(backend.months[_uid], {
          '2026-10': monthOf([older]),
          '2026-12': monthOf([here]),
        });
      },
    );

    test('finds an old month another device sent late', () async {
      final first = await service().syncHistory(
        uid: _uid,
        local: [here],
        months: null,
        readTo: null,
      );
      expect(first!.readTo, isNull, reason: 'nothing was there to read');
      final second = await service().syncHistory(
        uid: _uid,
        local: [here],
        months: {'2026-12'},
        readTo: first.readTo,
      );
      expect(second!.readTo, _today);

      backend.serverTime = _today.add(const Duration(days: 5));
      await syncHistory([older]);
      final third = await service().syncHistory(
        uid: _uid,
        local: [here],
        months: {'2026-12'},
        readTo: second.readTo,
      );

      expect(third!.found.single.id, 'older');
      expect(third.readTo, backend.serverTime);
    });

    test('a damaged entry is skipped, not deleted', () async {
      final damaged = <String, Object?>{
        'text': 'x',
        'no-date': {...there.toMap(), 'id': 'no-date', 'date': null},
        'short-date': {...there.toMap(), 'id': 'short-date', 'date': '2026'},
        'new-kind': {...there.toMap(), 'id': 'new-kind', 'kind': 'prayer'},
        'other-id': there.toMap(),
        'other-month': {...older.toMap(), 'id': 'other-month'},
      };
      backend.months[_uid] = {
        '2026-12': month({...damaged, 'there': there.toMap()}),
      };

      expect(await syncHistory([here]), ['there']);

      expect(
        backend.months[_uid]!['2026-12'],
        month({...damaged, 'there': there.toMap(), 'here': here.toMap()}),
      );
    });

    test('an entry the account has is never changed', () async {
      backend.months[_uid] = {
        '2026-12': month({'here': 'damaged'}),
      };

      expect(await syncHistory([here]), isEmpty);
      expect(backend.historyWrites, 0);
    });

    test('a month that can\'t be read is left alone', () async {
      backend.months[_uid] = {
        '2026-12': {'entries': 'x'},
      };

      expect(await syncHistory([here]), isEmpty);
      expect(backend.historyWrites, 0);
    });

    test('an entry here without an id or a real date is not sent', () async {
      expect(await syncHistory([entry('', '2026-12-28'), here]), isEmpty);
      expect(backend.months[_uid], {
        '2026-12': monthOf([here]),
      });
    });

    test('a retried transaction keeps what the other device added', () async {
      var retried = false;
      backend.onConflict = () {
        if (retried) return false;
        backend.months[_uid] = {
          '2026-12': monthOf([there]),
        };
        return retried = true;
      };

      expect(await syncHistory([here], months: {'2026-12'}, readTo: _today), [
        'there',
      ]);
      expect(backend.months[_uid]!['2026-12'], monthOf([there, here]));
    });

    test('an error gives null and logs only its code', () async {
      final logs = <String?>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => logs.add(message);
      addTearDown(() => debugPrint = original);
      backend.onHistory = () => throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'users/reader',
      );

      expect(await syncHistory([here]), isNull);
      expect(logs, ['History sync failed: permission-denied']);
    });

    test('a server that answers too late saves nothing', () async {
      for (final months in [
        null,
        {'2026-12'},
      ]) {
        final answer = Completer<void>();
        backend.onHistory = () => answer.future;

        expect(
          await syncHistory(
            [here],
            months: months,
            readTo: months == null ? null : _today,
            using: service(timeout: const Duration(milliseconds: 20)),
          ),
          isNull,
        );
        answer.complete();
        await pumpEventQueue();

        expect(backend.months, isEmpty);
      }
    });
  });
}

class _CapturingBackend extends Fake implements ProgressBackend {
  _CapturingBackend(this._onSave);

  final void Function(Map<String, dynamic>? saved) _onSave;

  @override
  Future<void> update(
    String uid,
    Map<String, dynamic>? Function(Map<String, dynamic>? remote) change,
  ) async => _onSave(change(null));
}
