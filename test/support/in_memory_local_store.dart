import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/sync/models/sync_state.dart';

/// Hive-free [LocalStoreService] for provider and router tests. Settings,
/// stats, and discipline progress are backed; any other call throws.
class InMemoryLocalStore implements LocalStoreService {
  InMemoryLocalStore({
    this.settings = const UserSettings(),
    this.stats = const UserStats(),
    this.quizResults = const QuizResultRecord(),
    this.bigStoryProgress = const BigStoryProgress(),
    String currentBook = 'Mark',
    int currentChapter = 5,
  }) : _discipline = DisciplineProgress(
         currentBook: currentBook,
         currentChapter: currentChapter,
       );

  UserSettings settings;
  UserStats stats;
  QuizResultRecord quizResults;
  BigStoryProgress bigStoryProgress;
  DisciplineProgress _discipline;

  @override
  UserSettings readSettings() => settings;

  @override
  Future<void> writeSettings(UserSettings value) async {
    settings = value;
  }

  @override
  UserStats readStats() => stats;

  @override
  Future<void> writeStats(UserStats value) async {
    stats = value;
  }

  @override
  DisciplineProgress readDisciplineProgress() => _discipline;

  @override
  Future<void> writeDisciplineProgress(DisciplineProgress progress) async {
    _discipline = progress;
  }

  @override
  BigStoryProgress readBigStoryProgress() => bigStoryProgress;

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) async {
    bigStoryProgress = progress;
  }

  @override
  QuizResultRecord readQuizResults() => quizResults;

  @override
  Future<void> writeQuizResults(QuizResultRecord results) async {
    quizResults = results;
  }

  /// Reading-history entries in write order.
  final List<LedgerEntry> ledger = [];

  @override
  List<LedgerEntry> readLedgerEntries() => List.of(ledger);

  @override
  Future<void> writeLedgerEntry(LedgerEntry entry) async {
    ledger
      ..removeWhere((saved) => saved.id == entry.id)
      ..add(entry);
  }

  @override
  Future<void> clearLedger() async => ledger.clear();

  SyncState? syncState;

  @override
  SyncState? readSyncState() => syncState;

  @override
  Future<void> writeSyncState(SyncState state) async {
    syncState = state;
  }

  @override
  Future<void> clearSyncState() async {
    syncState = null;
  }

  @override
  Future<void> clearProgress() async {
    stats = const UserStats();
    quizResults = const QuizResultRecord();
    bigStoryProgress = const BigStoryProgress();
    _discipline = const DisciplineProgress();
    ledger.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
