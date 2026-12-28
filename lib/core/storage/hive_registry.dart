import 'package:hive/hive.dart';

import 'hive_adapters.dart';

abstract final class HiveTypeIds {
  static const int userStats = 0;
  static const int userSettings = 1;
  static const int bigStoryProgress = 2;
  static const int disciplineProgress = 3;
  static const int quizResults = 4;
  static const int ledgerEntry = 5;
}

abstract final class HiveBoxNames {
  static const String stats = 'stats';
  static const String settings = 'settings';
  static const String bigStoryProgress = 'big_story_progress';
  static const String disciplineProgress = 'discipline_progress';
  static const String quizResults = 'quiz_results';
  static const String ledger = 'ledger';
  static const String sync = 'sync';
}

/// Idempotent — safe to call more than once (tests, hot restart).
void registerHiveAdapters() {
  _register(UserStatsAdapter());
  _register(UserSettingsAdapter());
  _register(BigStoryProgressAdapter());
  _register(DisciplineProgressAdapter());
  _register(QuizResultRecordAdapter());
  _register(LedgerEntryAdapter());
}

void _register<T>(TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(adapter.typeId)) {
    Hive.registerAdapter<T>(adapter);
  }
}
