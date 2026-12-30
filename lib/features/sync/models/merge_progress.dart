import 'dart:math';

import '../../../core/models/sabbath_day.dart';
import '../../../core/utils/date_utils.dart';
import '../../big_story/models/big_story_progress.dart';
import '../../big_story/models/quiz_result.dart';
import '../../discipline/models/discipline_progress.dart';
import '../../gamification/models/user_stats.dart';
import '../../settings/models/user_settings.dart';
import 'synced_progress.dart';

/// A last-read date further ahead than this is bad data, as in KIN-158.
const maxLastReadSkewDays = 2;

/// Combines this device's progress with the account's.
///
/// [base] is what both held after the last sync, or null on the first one.
/// Finished chapters, stories, quizzes and XP are only ever added to. For the
/// rest, the side that changed since [base] wins.
SyncedProgress mergeProgress({
  required SyncedProgress local,
  required SyncedProgress remote,
  required SyncedProgress? base,
  required DateTime today,
}) {
  final quizzes = _mergeQuizzes(
    local.quizResults,
    remote.quizResults,
    base?.quizResults,
  );
  final settings = _mergeSettings(
    local.settings,
    remote.settings,
    base?.settings,
  );
  return SyncedProgress(
    settings: settings,
    quizResults: quizzes,
    bigStory: _mergeBigStory(local.bigStory, remote.bigStory),
    discipline: _mergeDiscipline(
      local.discipline,
      remote.discipline,
      base?.discipline,
    ),
    stats: _mergeStats(local.stats, remote.stats, base?.stats, quizzes, {
      local.settings.sabbathDay,
      remote.settings.sabbathDay,
    }, today),
  );
}

/// The changed side's value. Both changed: this device's, the one in hand.
/// Never synced before: the account's.
T _changed<T>(T local, T remote, T? base, {required bool hasBase}) {
  if (!hasBase) return remote;
  return local == base ? remote : local;
}

QuizResultRecord _mergeQuizzes(
  QuizResultRecord local,
  QuizResultRecord remote,
  QuizResultRecord? base,
) {
  final merged = {...remote.byStory};
  for (final MapEntry(key: story, value: mine) in local.byStory.entries) {
    final theirs = merged[story];
    if (theirs == null) {
      merged[story] = mine;
      continue;
    }
    final best = _isBetter(theirs, mine) ? theirs : mine;
    final before = base?[story];
    merged[story] = StoryQuizResult(
      correctCount: best.correctCount,
      questionCount: best.questionCount,
      xpAwarded: max(mine.xpAwarded, theirs.xpAwarded),
      // Only for the finish screen. Following the changed side stops two
      // devices from overwriting each other's value on every sync.
      lastAward: before != null && mine.lastAward == before.lastAward
          ? theirs.lastAward
          : mine.lastAward ?? theirs.lastAward,
    );
  }
  return QuizResultRecord(byStory: Map.unmodifiable(merged));
}

/// More right answers; on a tie a perfect score, then the longer quiz.
bool _isBetter(StoryQuizResult a, StoryQuizResult b) {
  if (a.correctCount != b.correctCount) return a.correctCount > b.correctCount;
  if (a.perfect != b.perfect) return a.perfect;
  return a.questionCount > b.questionCount;
}

BigStoryProgress _mergeBigStory(BigStoryProgress a, BigStoryProgress b) =>
    BigStoryProgress(
      currentStoryIndex: max(a.currentStoryIndex, b.currentStoryIndex),
      completedStories: List.unmodifiable(
        {...a.completedStories, ...b.completedStories}.toList()..sort(),
      ),
      quizScores: Map.unmodifiable({
        for (final story in {...a.quizScores.keys, ...b.quizScores.keys})
          story: max(a.quizScores[story] ?? 0, b.quizScores[story] ?? 0),
      }),
    );

DisciplineProgress _mergeDiscipline(
  DisciplineProgress local,
  DisciplineProgress remote,
  DisciplineProgress? base,
) {
  // An account that has read nothing has no place to go back to. That is also
  // what a damaged record looks like.
  final keepLocal =
      remote.completedChapters.isEmpty ||
      (base != null &&
          (local.currentBook != base.currentBook ||
              local.currentChapter != base.currentChapter));
  final place = keepLocal ? local : remote;
  return DisciplineProgress(
    activePlan: _changed(
      local.activePlan,
      remote.activePlan,
      base?.activePlan,
      hasBase: base != null,
    ),
    currentBook: place.currentBook,
    currentChapter: place.currentChapter,
    completedChapters: List.unmodifiable({
      ...remote.completedChapters,
      ...local.completedChapters,
    }),
  );
}

UserSettings _mergeSettings(
  UserSettings local,
  UserSettings remote,
  UserSettings? base,
) {
  T pick<T>(T Function(UserSettings) field) => _changed(
    field(local),
    field(remote),
    base == null ? null : field(base),
    hasBase: base != null,
  );
  final sabbath = pick((s) => s.sabbathDay);
  return local.copyWith(
    sabbathDay: sabbath,
    clearSabbathDay: sabbath == null,
    readingPlan: pick((s) => s.readingPlan),
    theme: pick((s) => s.theme),
    notificationTime: pick((s) => s.notificationTime),
  );
}

UserStats _mergeStats(
  UserStats local,
  UserStats remote,
  UserStats? base,
  QuizResultRecord quizzes,
  Set<SabbathDay?> restDays,
  DateTime today,
) {
  final paid = quizzes.byStory.values.fold(0, (sum, r) => sum + r.xpAwarded);
  final streak = _mergeStreak(
    _withoutStepBack(local, base, today),
    remote,
    base,
    restDays,
    today,
  );
  return UserStats(
    streakCount: streak.count,
    lastReadDate: streak.lastRead,
    longestStreak: [
      local.longestStreak,
      remote.longestStreak,
      streak.count,
    ].reduce(max),
    totalXp: [local.totalXp, remote.totalXp, paid].reduce(max),
    graceResetsUsed: max(local.graceResetsUsed, remote.graceResetsUsed),
  );
}

/// [local], or [base] when the last-read day here is before it: that one was
/// read while this device's clock was behind.
///
/// Not when [base] is after [today]. A clock was ahead then, and going back is
/// the repair (KIN-158). The account's own day only goes back for that reason,
/// since each device corrects a slow day here before it saves.
UserStats _withoutStepBack(UserStats local, UserStats? base, DateTime today) {
  if (base == null) return local;
  final day = _usableDay(local, today);
  final synced = _usableDay(base, today);
  return day != null &&
          synced != null &&
          day.isBefore(synced) &&
          !synced.isAfter(today)
      ? base
      : local;
}

typedef _Streak = ({int count, String? lastRead});

_Streak _mergeStreak(
  UserStats local,
  UserStats remote,
  UserStats? base,
  Set<SabbathDay?> restDays,
  DateTime today,
) {
  _Streak of(UserStats s) => (count: s.streakCount, lastRead: s.lastReadDate);

  final localDay = _usableDay(local, today);
  final remoteDay = _usableDay(remote, today);
  if (localDay == null && remoteDay == null) {
    // Nothing to compare by. Keep the higher count, as KIN-158 does.
    final byCount = local.streakCount.compareTo(remote.streakCount);
    final order = byCount != 0
        ? byCount
        : (local.lastReadDate ?? '').compareTo(remote.lastReadDate ?? '');
    return of(order >= 0 ? local : remote);
  }
  if (remoteDay == null) return of(local);
  if (localDay == null) return of(remote);

  // Only one side moved, so its streak already continues the other.
  if (base != null && of(remote) == of(base)) return of(local);
  if (base != null && of(local) == of(base)) return of(remote);

  final localIsNewer = !localDay.isBefore(remoteDay);
  final newer = of(localIsNewer ? local : remote);
  final older = of(localIsNewer ? remote : local);
  final from = localIsNewer ? remoteDay : localDay;
  final to = localIsNewer ? localDay : remoteDay;

  // Days the newer side had to read to pick up where the older one stopped:
  // every day in between except rest days, and [to] itself, which it did read
  // even if it is a rest day. The two sides can have different rest days.
  // Taking the kinder one gives the same streak whichever device merges.
  final between = [
    for (final restDay in restDays)
      DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: from,
        asOfDay: to,
        sabbathDay: restDay,
      ),
  ].reduce(min);
  final needed = between + (from.isBefore(to) ? 1 : 0);
  if (newer.count < needed) return newer;
  return (
    count: max(newer.count, older.count + needed),
    lastRead: newer.lastRead,
  );
}

/// The last-read day, or null when it can't be trusted: missing, too far
/// ahead, or next to a count of 0, which only a damaged record has.
DateTime? _usableDay(UserStats stats, DateTime today) {
  final day = stats.streakCount < 1
      ? null
      : DateTime.tryParse(stats.lastReadDate ?? '');
  if (day == null) return null;
  return DateUtils.calendarDaysBetween(today, day) > maxLastReadSkewDays
      ? null
      : DateUtils.calendarDay(day);
}
