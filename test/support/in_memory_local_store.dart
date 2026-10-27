import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

/// Hive-free [LocalStoreService] for provider and router tests. Only settings
/// and discipline progress are backed; any other call throws.
class InMemoryLocalStore implements LocalStoreService {
  InMemoryLocalStore({
    this.settings = const UserSettings(),
    String currentBook = 'Mark',
    int currentChapter = 5,
  }) : _discipline = DisciplineProgress(
         currentBook: currentBook,
         currentChapter: currentChapter,
       );

  UserSettings settings;
  DisciplineProgress _discipline;

  @override
  UserSettings readSettings() => settings;

  @override
  Future<void> writeSettings(UserSettings value) async {
    settings = value;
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
