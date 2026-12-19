import 'package:kindling/core/models/sabbath_day.dart';

// Kaiomen-specific date utilities for streak/Sabbath logic
// (distinct from Flutter Material's DateUtils; import with prefix/hide if needed).
/// Date-related helpers for streak, Sabbath, and Grace Reset logic.
abstract final class DateUtils {
  /// Local calendar date at 00:00:00.000 for [date]'s year/month/day.
  ///
  /// Note: this **reinterprets** a UTC [DateTime]'s year/month/day fields as
  /// local date components; it does not perform a timezone conversion.
  static DateTime calendarDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// [date]'s local calendar day as `YYYY-MM-DD`, the format the streak
  /// stores in `lastReadDate`.
  static String isoDay(DateTime date) {
    final d = calendarDay(date);
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dayNum = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dayNum';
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

    // Use UTC-normalized Y/M/D to avoid DST-related off-by-one errors when
    // crossing spring-forward / fall-back transitions in the local timezone.
    final fromUtc = DateTime.utc(fromDay.year, fromDay.month, fromDay.day);
    final toUtc = DateTime.utc(toDay.year, toDay.month, toDay.day);

    return toUtc.difference(fromUtc).inDays;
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

    final totalDays = calendarDaysBetween(lastActivity, asOf);

    // No full calendar days strictly between lastActivity and asOf.
    if (totalDays <= 1) {
      return 0;
    }

    final sabbathWeekday =
        sabbathDay != null ? _weekdayForSabbathDay(sabbathDay) : null;
    var missed = 0;

    // Walk forward one *calendar* day at a time using weekday arithmetic to
    // avoid DST-sensitive Duration-based increments.
    for (var offset = 1; offset < totalDays; offset++) {
      final weekday = ((lastActivity.weekday - 1 + offset) %
              DateTime.daysPerWeek) +
          1;

      if (sabbathWeekday != null && weekday == sabbathWeekday) {
        continue;
      }

      missed++;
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
  ///
  /// When both could conceptually apply (e.g. Sabbath and a multi-day gap),
  /// [shouldResetStreak] takes precedence for provider authors (KIN-13).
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

