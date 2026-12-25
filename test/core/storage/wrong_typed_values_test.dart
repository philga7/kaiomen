import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/storage/hive_adapters.dart';
import 'package:kindling/core/storage/hive_registry.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/ledger/providers/ledger_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

// KIN-67: main.dart opens every box before runApp, and opening a box decodes
// every record in it. One wrong-typed value must not stop the app.

/// Stand-ins the real adapters accept, so a test can save any raw map.
class _RawStats extends Fake implements UserStats {
  _RawStats(this.raw);
  final Map<String, dynamic> raw;
  @override
  Map<String, dynamic> toMap() => raw;
}

class _RawSettings extends Fake implements UserSettings {
  _RawSettings(this.raw);
  final Map<String, dynamic> raw;
  @override
  Map<String, dynamic> toMap() => raw;
}

class _RawBigStory extends Fake implements BigStoryProgress {
  _RawBigStory(this.raw);
  final Map<String, dynamic> raw;
  @override
  Map<String, dynamic> toMap() => raw;
}

class _RawDiscipline extends Fake implements DisciplineProgress {
  _RawDiscipline(this.raw);
  final Map<String, dynamic> raw;
  @override
  Map<String, dynamic> toMap() => raw;
}

class _RawQuizResults extends Fake implements QuizResultRecord {
  _RawQuizResults(this.raw);
  final Map<String, dynamic> raw;
  @override
  Map<String, dynamic> toMap() => raw;
}

class _RawLedgerEntry extends Fake implements LedgerEntry {
  _RawLedgerEntry(this.raw);
  final Map<String, dynamic> raw;
  @override
  Map<String, dynamic> toMap() => raw;
}

/// Writes a map whose field names are not all Strings, which no model can.
class _RawMap {
  _RawMap(this.raw);
  final Map<Object?, Object?> raw;
}

class _RawMapAdapter extends TypeAdapter<_RawMap> {
  @override
  final int typeId = HiveTypeIds.userStats;
  @override
  _RawMap read(BinaryReader reader) => _RawMap(reader.readMap());
  @override
  void write(BinaryWriter writer, _RawMap obj) => writer.writeMap(obj.raw);
}

const _stats = {
  'streak_count': 4,
  'longest_streak': 9,
  'total_xp': 320,
  'last_read_date': '2026-12-22',
  'grace_resets_used': 1,
};

const _settings = {
  'sabbath_day': 6,
  'notification_enabled': false,
  'notification_time': '21:30',
  'theme': 'dark',
  'notification_tone': 'standard',
  'onboarding_complete': true,
  'storage_persist_result': 'granted',
  'guest_nudge_home_dismissed_at': '2026-12-20T08:00:00.000Z',
  'reading_plan': 'discipline',
};

const _bigStory = {
  'current_story_index': 2,
  'completed_stories': [0, 1],
  'quiz_scores': {'0': 2, '1': 1},
};

const _discipline = {
  'active_plan': 'chronological',
  'current_book': 'Mark',
  'current_chapter': 3,
  'completed_chapters': ['Mark_1', 'Mark_2'],
};

const _quizResult = {
  'correct_count': 2,
  'question_count': 2,
  'xp_awarded': 75,
  'last_award': 25,
};

const _ledgerEntry = {
  'id': 'quizScored-1',
  'date': '2026-12-19',
  'kind': 'quizScored',
  'title': 'The Arrival',
  'detail': 'Quiz 2 of 2',
  'xp': 75,
  'recorded_at': 1766154600000000,
};

/// Values whose type differs from [good]'s, plus nums that have no int.
List<Object> _wrongFor(Object? good) => [
  if (good is! String) 'junk',
  if (good is! num) 7,
  if (good is! bool) true,
  if (good is! List) [1, 'a'],
  if (good is! Map) {1: 'a'},
  double.nan,
  double.infinity,
  double.negativeInfinity,
];

void main() {
  /// Every field in [values] in turn holds every wrong type. It must read as
  /// its default while the other fields keep their values. A field that is not
  /// in [values] starts at its default.
  void expectFieldDefaults(
    String model,
    Map<String, Object> values,
    Map<String, dynamic> defaults,
    Map<String, dynamic> Function(Map<String, dynamic>) read,
  ) {
    final good = {...defaults, ...values};
    group('$model.fromMap', () {
      test('reads a well-typed map unchanged', () {
        expect(read(good), good);
      });

      for (final field in values.keys) {
        test('falls back to the default for a wrong-typed $field', () {
          final expected = {...good, field: defaults[field]}
            ..removeWhere((key, _) => !defaults.containsKey(key));
          for (final wrong in _wrongFor(good[field])) {
            expect(
              read({...good, field: wrong}),
              expected,
              reason: '$field: $wrong',
            );
          }
        });
      }
    });
  }

  expectFieldDefaults(
    'UserStats',
    _stats,
    const UserStats().toMap(),
    (map) => UserStats.fromMap(map).toMap(),
  );
  expectFieldDefaults(
    'UserSettings',
    _settings,
    const UserSettings().toMap(),
    (map) => UserSettings.fromMap(map).toMap(),
  );
  expectFieldDefaults(
    'BigStoryProgress',
    _bigStory,
    const BigStoryProgress().toMap(),
    (map) => BigStoryProgress.fromMap(map).toMap(),
  );
  expectFieldDefaults(
    'DisciplineProgress',
    _discipline,
    const DisciplineProgress().toMap(),
    (map) => DisciplineProgress.fromMap(map).toMap(),
  );

  test('StoryQuizResult.fromMap falls back per field', () {
    expect(StoryQuizResult.fromMap(_quizResult).toMap(), _quizResult);
    for (final field in _quizResult.keys) {
      for (final wrong in _wrongFor(0)) {
        final expected = {..._quizResult, field: 0};
        if (field == 'last_award') expected.remove(field);
        expect(
          StoryQuizResult.fromMap({..._quizResult, field: wrong}).toMap(),
          expected,
          reason: '$field: $wrong',
        );
      }
    }
  });

  test('LedgerEntry.fromMap falls back per field that has a default', () {
    expect(LedgerEntry.fromMap(_ledgerEntry).toMap(), _ledgerEntry);
    const defaults = {
      'id': '',
      'title': '',
      'detail': null,
      'xp': null,
      'recorded_at': 0,
    };
    for (final MapEntry(key: field, value: fallback) in defaults.entries) {
      for (final wrong in _wrongFor(_ledgerEntry[field])) {
        final expected = {..._ledgerEntry, field: fallback}
          ..removeWhere((_, value) => value == null);
        expect(
          LedgerEntry.fromMap({..._ledgerEntry, field: wrong}).toMap(),
          expected,
          reason: '$field: $wrong',
        );
      }
    }
  });

  test('LedgerEntry.fromMap survives a recorded_at no DateTime can hold', () {
    for (final wrong in [9e18, -9e18, 1e300, -1e300]) {
      final entry = LedgerEntry.fromMap({
        ..._ledgerEntry,
        'recorded_at': wrong,
      });
      expect(entry.recordedAt.microsecondsSinceEpoch, 0, reason: '$wrong');
      expect(entry.title, 'The Arrival');
    }
  });

  group('LocalStoreService with damaged records in Hive', () {
    late Directory tempDir;
    const store = LocalStoreService();

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('wrong_typed_test');
      Hive.init(tempDir.path);
      await LocalStoreService.init();
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    });

    Future<void> save<T>(String boxName, T record, {String? key}) =>
        Hive.box<T>(boxName).put(key ?? LocalStoreService.recordKey, record);

    /// What a page reload does: the boxes are decoded again from disk.
    Future<void> restart() async {
      await Hive.close();
      await LocalStoreService.init();
    }

    test('every box opens, and each keeps its good values', () async {
      await save<UserStats>(
        HiveBoxNames.stats,
        _RawStats({..._stats, 'streak_count': 'four'}),
      );
      await save<UserSettings>(
        HiveBoxNames.settings,
        _RawSettings({..._settings, 'notification_time': 730}),
      );
      await save<BigStoryProgress>(
        HiveBoxNames.bigStoryProgress,
        _RawBigStory({
          'current_story_index': double.nan,
          'completed_stories': [0, 'one', null, 1, double.infinity],
          'quiz_scores': {'0': 2, 'x': 1, '1': 'two', '2': 0},
        }),
      );
      await save<DisciplineProgress>(
        HiveBoxNames.disciplineProgress,
        _RawDiscipline({
          ..._discipline,
          'completed_chapters': ['Mark_1', 7, null, 'Mark_2'],
        }),
      );
      await save<QuizResultRecord>(
        HiveBoxNames.quizResults,
        _RawQuizResults({
          'by_story': {
            '1': _quizResult,
            '2': 'junk',
            '3': {..._quizResult, 'xp_awarded': 'lots', 9: 'x'},
          },
        }),
      );

      await restart();

      expect(store.readStats().toMap(), {..._stats, 'streak_count': 0});
      expect(store.readSettings().toMap(), {
        ...const UserSettings().toMap(),
        ..._settings,
        'notification_time': defaultNotificationTime,
      });
      expect(store.readBigStoryProgress().toMap(), {
        'current_story_index': 0,
        'completed_stories': [0, 1],
        'quiz_scores': {'0': 2, '2': 0},
      });
      expect(store.readDisciplineProgress().toMap(), _discipline);
      expect(store.readQuizResults().toMap(), {
        'by_story': {
          '1': _quizResult,
          '3': {..._quizResult, 'xp_awarded': 0},
        },
      });
    });

    test('a quiz record that is not a map of stories reads as empty', () async {
      await save<QuizResultRecord>(
        HiveBoxNames.quizResults,
        _RawQuizResults({'by_story': 'junk'}),
      );
      await restart();
      expect(store.readQuizResults().byStory, isEmpty);
    });

    test('a field whose name is not text is skipped', () async {
      await Hive.box<UserStats>(HiveBoxNames.stats).close();
      Hive.registerAdapter(_RawMapAdapter(), override: true);
      addTearDown(
        () => Hive.registerAdapter(UserStatsAdapter(), override: true),
      );
      final raw = await Hive.openBox<_RawMap>(HiveBoxNames.stats);
      await raw.put(LocalStoreService.recordKey, _RawMap({..._stats, 5: 'x'}));
      await raw.close();
      Hive.registerAdapter(UserStatsAdapter(), override: true);

      await restart();

      expect(store.readStats().toMap(), _stats);
    });

    test('a damaged history entry leaves the rest of the ledger', () async {
      Future<void> log(String id, Map<String, dynamic> changes) =>
          save<LedgerEntry>(
            HiveBoxNames.ledger,
            _RawLedgerEntry({..._ledgerEntry, 'id': id, ...changes}),
            key: id,
          );
      await log('good', {});
      await log('bad-xp', {'xp': 'lots', 'date': '2026-12-18'});
      // Without a day or a kind there is nothing true to show.
      await log('bad-date', {'date': 20261219});
      await log('no-date', {'date': null});
      await log('bad-kind', {'kind': 3});
      await log('unknown-kind', {'kind': 'fromANewerVersion'});

      await restart();

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final ledger = container.read(ledgerProvider);
      expect(ledger.entries.map((entry) => entry.id), ['good', 'bad-xp']);
      expect(ledger.entries.last.xp, isNull);
      expect(ledger.entries.last.title, 'The Arrival');
      expect(ledger.byMonth().keys, ['2026-12']);
      // Left out of the log, not deleted from the reader's storage.
      expect(Hive.box<LedgerEntry>(HiveBoxNames.ledger), hasLength(6));
    });
  });
}
