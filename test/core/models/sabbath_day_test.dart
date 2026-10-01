import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';

void main() {
  group('sabbathDayToStorage', () {
    test('Sunday -> 0', () {
      expect(sabbathDayToStorage(SabbathDay.sunday), 0);
    });

    test('Saturday -> 6', () {
      expect(sabbathDayToStorage(SabbathDay.saturday), 6);
    });

    test('null (disabled) -> -1', () {
      expect(sabbathDayToStorage(null), -1);
      expect(sabbathDisabledStorageValue, -1);
    });
  });

  group('sabbathDayFromStorage', () {
    test('0 -> Sunday', () {
      expect(sabbathDayFromStorage(0), SabbathDay.sunday);
    });

    test('6 -> Saturday', () {
      expect(sabbathDayFromStorage(6), SabbathDay.saturday);
    });

    test('-1 -> null (disabled)', () {
      expect(sabbathDayFromStorage(-1), isNull);
    });

    test('7 (out of range) -> null', () {
      expect(sabbathDayFromStorage(7), isNull);
    });
  });

  test('every SabbathDay round-trips through storage', () {
    for (final day in SabbathDay.values) {
      expect(sabbathDayFromStorage(sabbathDayToStorage(day)), day);
    }
  });
}
