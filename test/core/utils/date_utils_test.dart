import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/utils/date_utils.dart';

void main() {
  DateTime _baseDate() => DateTime(2026, 1, 1);

  DateTime _dateForWeekday(int targetWeekday) {
    final base = _baseDate();
    final delta = (targetWeekday - base.weekday + 7) % 7;
    return base.add(Duration(days: delta));
  }

  group('DateUtils.calendarDay', () {
    test('calendarDay strips time', () {
      final dateTime =
          DateTime(2026, 4, 9, 15, 30, 45, 123, 456); // arbitrary time

      final result = DateUtils.calendarDay(dateTime);

      expect(result, DateTime(2026, 4, 9));
    });
  });

  group('DateUtils.isSabbath', () {
    test('returns false when sabbathDay is null', () {
      final date = _baseDate();

      expect(DateUtils.isSabbath(date, null), isFalse);
    });

    test('true/false for each SabbathDay mapping', () {
      final mapping = <SabbathDay, int>{
        SabbathDay.sunday: DateTime.sunday,
        SabbathDay.monday: DateTime.monday,
        SabbathDay.tuesday: DateTime.tuesday,
        SabbathDay.wednesday: DateTime.wednesday,
        SabbathDay.thursday: DateTime.thursday,
        SabbathDay.friday: DateTime.friday,
        SabbathDay.saturday: DateTime.saturday,
      };

      mapping.forEach((sabbathDay, weekday) {
        final sabbathDate = _dateForWeekday(weekday);
        final nonSabbathDate =
            _dateForWeekday(((weekday) % DateTime.saturday) + 1);

        expect(
          DateUtils.isSabbath(sabbathDate, sabbathDay),
          isTrue,
          reason: 'Expected $sabbathDay to match weekday $weekday',
        );

        expect(
          DateUtils.isSabbath(nonSabbathDate, sabbathDay),
          isFalse,
          reason: 'Expected $sabbathDay not to match weekday ${nonSabbathDate.weekday}',
        );
      });
    });
  });

  group('DateUtils.consecutiveMissedNonSabbathDays', () {
    test('gap with only Sabbath between activity days -> 0 missed', () {
      final monday = _dateForWeekday(DateTime.monday);
      final lastActivityDay = monday.add(const Duration(days: 1)); // Tuesday
      final asOfDay = monday.add(const Duration(days: 3)); // Thursday

      final missed = DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: lastActivityDay,
        asOfDay: asOfDay,
        sabbathDay: SabbathDay.wednesday, // Wednesday in the middle is Sabbath
      );

      expect(missed, 0);
    });

    test('one non-Sabbath miss -> grace eligible, not reset', () {
      final monday = _dateForWeekday(DateTime.monday);
      final lastActivityDay = monday; // Monday
      final asOfDay = monday.add(const Duration(days: 2)); // Wednesday

      final missed = DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: lastActivityDay,
        asOfDay: asOfDay,
        sabbathDay: SabbathDay.sunday,
      );

      expect(missed, 1);
      expect(
        DateUtils.isGraceResetEligible(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.sunday,
        ),
        isTrue,
      );
      expect(
        DateUtils.shouldResetStreak(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.sunday,
        ),
        isFalse,
      );
    });

    test('two non-Sabbath misses -> reset, not grace eligible', () {
      final monday = _dateForWeekday(DateTime.monday);
      final lastActivityDay = monday; // Monday
      final asOfDay = monday.add(const Duration(days: 3)); // Thursday

      final missed = DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: lastActivityDay,
        asOfDay: asOfDay,
        sabbathDay: SabbathDay.sunday,
      );

      expect(missed, 2);
      expect(
        DateUtils.isGraceResetEligible(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.sunday,
        ),
        isFalse,
      );
      expect(
        DateUtils.shouldResetStreak(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.sunday,
        ),
        isTrue,
      );
    });

    test(
        'Sabbath in the middle of multi-day gap does not count toward miss count',
        () {
      final monday = _dateForWeekday(DateTime.monday);
      final lastActivityDay = monday; // Monday
      final asOfDay = monday.add(const Duration(days: 4)); // Friday

      final missed = DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: lastActivityDay,
        asOfDay: asOfDay,
        sabbathDay: SabbathDay.wednesday,
      );

      expect(missed, 2);
    });

    test('lastActivityDay same as asOfDay -> 0 missed', () {
      final day = _dateForWeekday(DateTime.monday);

      final missed = DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: day,
        asOfDay: day,
        sabbathDay: SabbathDay.sunday,
      );

      expect(missed, 0);
    });

    test('lastActivityDay after asOfDay -> 0 missed', () {
      final asOfDay = _dateForWeekday(DateTime.monday);
      final lastActivityDay = asOfDay.add(const Duration(days: 1));

      final missed = DateUtils.consecutiveMissedNonSabbathDays(
        lastActivityDay: lastActivityDay,
        asOfDay: asOfDay,
        sabbathDay: SabbathDay.sunday,
      );

      expect(missed, 0);
    });
  });

  group('DateUtils.isStreakPreservedWithoutActivity', () {
    test('returns true when today is Sabbath', () {
      final monday = _dateForWeekday(DateTime.monday);
      final asOfDay = monday.add(const Duration(days: 6)); // Sunday
      final lastActivityDay = monday.add(const Duration(days: 3)); // Thursday

      expect(
        DateUtils.isStreakPreservedWithoutActivity(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.sunday,
        ),
        isTrue,
      );
    });

    test(
        'returns true when zero missed non-Sabbath days after skipping Sabbaths',
        () {
      // last activity on Monday, Tuesday is Sabbath, asOfDay is Wednesday
      final monday = _dateForWeekday(DateTime.monday);
      final lastActivityDay = monday; // Monday
      final asOfDay = monday.add(const Duration(days: 2)); // Wednesday

      expect(
        DateUtils.consecutiveMissedNonSabbathDays(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.tuesday,
        ),
        0,
      );

      expect(
        DateUtils.isStreakPreservedWithoutActivity(
          lastActivityDay: lastActivityDay,
          asOfDay: asOfDay,
          sabbathDay: SabbathDay.tuesday,
        ),
        isTrue,
      );
    });
  });
}

