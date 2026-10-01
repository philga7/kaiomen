import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';

void main() {
  const defaultMap = <String, dynamic>{
    'streak_count': 0,
    'longest_streak': 0,
    'total_xp': 0,
    'last_read_date': null,
    'grace_resets_used': 0,
  };

  test('defaults encode to the expected map', () {
    expect(const UserStats().toMap(), defaultMap);
  });

  test('non-default instance round-trips through toMap/fromMap', () {
    const stats = UserStats(
      streakCount: 4,
      longestStreak: 12,
      totalXp: 350,
      lastReadDate: '2026-04-09',
      graceResetsUsed: 1,
    );
    final map = stats.toMap();

    expect(UserStats.fromMap(map).toMap(), map);
  });

  test('fromMap({}) yields defaults', () {
    expect(UserStats.fromMap({}).toMap(), defaultMap);
  });

  test('fromMap coerces non-int numbers', () {
    final stats = UserStats.fromMap({'total_xp': 42.0});

    expect(stats.totalXp, 42);
  });

  test('copyWith replaces only the given fields', () {
    final stats = const UserStats().copyWith(streakCount: 3, totalXp: 50);

    expect(stats.toMap(), {
      ...defaultMap,
      'streak_count': 3,
      'total_xp': 50,
    });
  });
}
