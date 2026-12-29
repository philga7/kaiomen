import '../../../core/utils/saved_values.dart';
import '../../big_story/models/big_story_progress.dart';
import '../../big_story/models/quiz_result.dart';
import '../../discipline/models/discipline_progress.dart';
import '../../gamification/models/user_stats.dart';
import '../../settings/models/user_settings.dart';

/// Everything the account keeps except the reading history, as one record.
class SyncedProgress {
  const SyncedProgress({
    this.stats = const UserStats(),
    this.settings = const UserSettings(),
    this.bigStory = const BigStoryProgress(),
    this.discipline = const DisciplineProgress(),
    this.quizResults = const QuizResultRecord(),
  });

  factory SyncedProgress.fromMap(Map<String, dynamic> map) => SyncedProgress(
    stats: UserStats.fromMap(savedFields(savedMap(map['stats']))),
    settings: UserSettings.fromMap(savedFields(savedMap(map['settings']))),
    bigStory: BigStoryProgress.fromMap(
      savedFields(savedMap(map['big_story_progress'])),
    ),
    discipline: DisciplineProgress.fromMap(
      savedFields(savedMap(map['discipline_progress'])),
    ),
    quizResults: QuizResultRecord.fromMap(
      savedFields(savedMap(map['quiz_results'])),
    ),
  );

  final UserStats stats;

  /// Only [settingsKeys] leave the device.
  final UserSettings settings;
  final BigStoryProgress bigStory;
  final DisciplineProgress discipline;
  final QuizResultRecord quizResults;

  static const settingsKeys = {
    'sabbath_day',
    'reading_plan',
    'theme',
    'notification_time',
  };

  Map<String, dynamic> toMap() => {
    'stats': stats.toMap(),
    'settings': {
      for (final entry in settings.toMap().entries)
        if (settingsKeys.contains(entry.key)) entry.key: entry.value,
    },
    'big_story_progress': bigStory.toMap(),
    'discipline_progress': discipline.toMap(),
    'quiz_results': quizResults.toMap(),
  };

  /// Whether both would be saved to the account as the same record.
  bool sameAs(SyncedProgress other) => sameSaved(toMap(), other.toMap());
}
