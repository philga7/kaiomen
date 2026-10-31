import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

/// Hive-free [LocalStoreService] for provider and router tests. Settings,
/// stats, and discipline progress are backed; any other call throws.
class InMemoryLocalStore implements LocalStoreService {
  InMemoryLocalStore({
    this.settings = const UserSettings(),
    this.stats = const UserStats(),
    String currentBook = 'Mark',
    int currentChapter = 5,
  }) : _discipline = DisciplineProgress(
         currentBook: currentBook,
         currentChapter: currentChapter,
       );

  UserSettings settings;
  UserStats stats;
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
