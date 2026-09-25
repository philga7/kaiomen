import 'package:kindling/core/models/sabbath_day.dart';

/// Date-related helpers for streak, Sabbath, and Grace Reset logic.
abstract final class DateUtils {
  /// Local calendar date at 00:00:00.000 for [date]'s year/month/day.
  static DateTime calendarDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// True when [date] falls on [sabbathDay]. False if [sabbathDay] is null.
  static bool isSabbath(DateTime date, SabbathDay? sabbathDay) {
    if (sabbathDay == null) {
      return false;
    }

    final weekday = calendarDay(date).weekday;
    return weekday == _weekdayForSabbathDay(sabbathDay);
  }

  /// Number of whole local calendar days from [from] to [to] (to - from).
  ///
  /// Uses [calendarDay]; negative if [to] is before [from].
  static int calendarDaysBetween(DateTime from, DateTime to) {
    final fromDay = calendarDay(from);
    final toDay = calendarDay(to);

    return toDay.difference(fromDay).inDays;
  }

  /// Count consecutive missed *non-Sabbath* days strictly after [lastActivityDay]
  /// up to (not including) [asOfDay], walking forward one calendar day at a time.
  ///
  /// Sabbath days in the gap do not increment the miss count.
  /// If [lastActivityDay] is on/after [asOfDay], returns 0.
  static int consecutiveMissedNonSabbathDays({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  }) {
    final lastActivity = calendarDay(lastActivityDay);
    final asOf = calendarDay(asOfDay);

    if (!lastActivity.isBefore(asOf)) {
      return 0;
    }

    var missed = 0;
    var current = lastActivity.add(const Duration(days: 1));

    while (current.isBefore(asOf)) {
      if (!isSabbath(current, sabbathDay)) {
        missed++;
      }
      current = current.add(const Duration(days: 1));
    }

    return missed;
  }

  /// True when exactly one consecutive missed non-Sabbath day exists in the gap
  /// between [lastActivityDay] and [asOfDay] (Grace Reset eligible per §5.4).
  static bool isGraceResetEligible({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  }) {
    return consecutiveMissedNonSabbathDays(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: sabbathDay,
        ) ==
        1;
  }

  /// True when streak must reset: two or more consecutive missed non-Sabbath days.
  static bool shouldResetStreak({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  }) {
    return consecutiveMissedNonSabbathDays(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: sabbathDay,
        ) >=
        2;
  }

  /// True when streak is preserved without requiring activity today.
  ///
  /// This is the case when today ([asOfDay]) is Sabbath, OR when there are
  /// zero missed non-Sabbath days since [lastActivityDay] (i.e. last activity
  /// was yesterday or today, after skipping Sabbaths in between).
  ///
  /// Prefer deriving from [consecutiveMissedNonSabbathDays] == 0
  /// OR [isSabbath]([asOfDay]).
  static bool isStreakPreservedWithoutActivity({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  }) {
    if (isSabbath(asOfDay, sabbathDay)) {
      return true;
    }

    return consecutiveMissedNonSabbathDays(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: sabbathDay,
        ) ==
        0;
  }

  static int _weekdayForSabbathDay(SabbathDay sabbathDay) {
    switch (sabbathDay) {
      case SabbathDay.monday:
        return DateTime.monday;
      case SabbathDay.tuesday:
        return DateTime.tuesday;
      case SabbathDay.wednesday:
        return DateTime.wednesday;
      case SabbathDay.thursday:
        return DateTime.thursday;
      case SabbathDay.friday:
        return DateTime.friday;
      case SabbathDay.saturday:
        return DateTime.saturday;
      case SabbathDay.sunday:
        return DateTime.sunday;
    }
  }
}

