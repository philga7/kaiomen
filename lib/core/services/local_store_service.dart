import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../features/big_story/models/big_story_progress.dart';
import '../../features/big_story/models/quiz_result.dart';
import '../../features/discipline/models/discipline_progress.dart';
import '../../features/gamification/models/user_stats.dart';
import '../../features/ledger/models/ledger_entry.dart';
import '../../features/settings/models/user_settings.dart';
import '../../features/sync/models/sync_state.dart';
import '../storage/hive_registry.dart';

class LocalStoreService {
  const LocalStoreService();

  static const String recordKey = 'current';

  /// Call after Hive.initFlutter() (app) or Hive.init(path) (tests).
  static Future<void> init() async {
    registerHiveAdapters();
    await Future.wait([
      Hive.openBox<UserStats>(HiveBoxNames.stats),
      Hive.openBox<UserSettings>(HiveBoxNames.settings),
      Hive.openBox<BigStoryProgress>(HiveBoxNames.bigStoryProgress),
      Hive.openBox<DisciplineProgress>(HiveBoxNames.disciplineProgress),
      Hive.openBox<QuizResultRecord>(HiveBoxNames.quizResults),
      Hive.openBox<LedgerEntry>(HiveBoxNames.ledger),
      Hive.openBox<Object?>(HiveBoxNames.sync),
    ]);
  }

  Box<UserStats> get _stats => Hive.box<UserStats>(HiveBoxNames.stats);
  Box<UserSettings> get _settings =>
      Hive.box<UserSettings>(HiveBoxNames.settings);
  Box<BigStoryProgress> get _bigStory =>
      Hive.box<BigStoryProgress>(HiveBoxNames.bigStoryProgress);
  Box<DisciplineProgress> get _discipline =>
      Hive.box<DisciplineProgress>(HiveBoxNames.disciplineProgress);
  Box<QuizResultRecord> get _quizResults =>
      Hive.box<QuizResultRecord>(HiveBoxNames.quizResults);
  Box<LedgerEntry> get _ledger => Hive.box<LedgerEntry>(HiveBoxNames.ledger);

  /// Plain maps, so it needs no adapter.
  Box<Object?> get _sync => Hive.box<Object?>(HiveBoxNames.sync);

  UserStats readStats() => _stats.get(recordKey) ?? const UserStats();

  Future<void> writeStats(UserStats stats) => _stats.put(recordKey, stats);

  UserSettings readSettings() =>
      _settings.get(recordKey) ?? const UserSettings();

  Future<void> writeSettings(UserSettings settings) =>
      _settings.put(recordKey, settings);

  BigStoryProgress readBigStoryProgress() =>
      _bigStory.get(recordKey) ?? const BigStoryProgress();

  Future<void> writeBigStoryProgress(BigStoryProgress progress) =>
      _bigStory.put(recordKey, progress);

  DisciplineProgress readDisciplineProgress() =>
      _discipline.get(recordKey) ?? const DisciplineProgress();

  Future<void> writeDisciplineProgress(DisciplineProgress progress) =>
      _discipline.put(recordKey, progress);

  QuizResultRecord readQuizResults() =>
      _quizResults.get(recordKey) ?? const QuizResultRecord();

  Future<void> writeQuizResults(QuizResultRecord results) =>
      _quizResults.put(recordKey, results);

  /// Every reading-history entry, in storage order. Empty on installs that
  /// predate the log: nothing is back-filled (KIN-170). Damaged entries are
  /// left out but stay in the box (KIN-67).
  List<LedgerEntry> readLedgerEntries() =>
      _ledger.values.where((entry) => entry.isReadable).toList();

  /// Saves [entry] under its own id. The log is append-only.
  Future<void> writeLedgerEntry(LedgerEntry entry) =>
      _ledger.put(entry.id, entry);

  /// Forgets everything the reader did, history included. Settings and the sync
  /// state stay.
  Future<void> clearProgress() => Future.wait([
    _stats.clear(),
    _bigStory.clear(),
    _discipline.clear(),
    _quizResults.clear(),
    clearLedger(),
  ]);

  /// Deletes the whole reading history, damaged entries too. For when another
  /// reader takes over this browser.
  Future<void> clearLedger() => _ledger.deleteAll(_ledger.keys.toList());

  /// Null before the first sync, and when the saved value is damaged.
  SyncState? readSyncState() => SyncState.fromSaved(_sync.get(recordKey));

  Future<void> writeSyncState(SyncState state) =>
      _sync.put(recordKey, state.toMap());

  Future<void> clearSyncState() => _sync.delete(recordKey);
}

final localStoreServiceProvider = Provider<LocalStoreService>(
  (ref) => const LocalStoreService(),
);
