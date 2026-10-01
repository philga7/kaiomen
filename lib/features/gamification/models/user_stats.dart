class UserStats {
  const UserStats({
    this.streakCount = 0,
    this.longestStreak = 0,
    this.totalXp = 0,
    this.lastReadDate,
    this.graceResetsUsed = 0,
  });

  factory UserStats.fromMap(Map<String, dynamic> map) {
    return UserStats(
      streakCount: (map['streak_count'] as num?)?.toInt() ?? 0,
      longestStreak: (map['longest_streak'] as num?)?.toInt() ?? 0,
      totalXp: (map['total_xp'] as num?)?.toInt() ?? 0,
      lastReadDate: map['last_read_date'] as String?,
      graceResetsUsed: (map['grace_resets_used'] as num?)?.toInt() ?? 0,
    );
  }

  final int streakCount;
  final int longestStreak;
  final int totalXp;

  /// ISO calendar date, e.g. `2026-04-09`; null when never read.
  final String? lastReadDate;
  final int graceResetsUsed;

  Map<String, dynamic> toMap() {
    return {
      'streak_count': streakCount,
      'longest_streak': longestStreak,
      'total_xp': totalXp,
      'last_read_date': lastReadDate,
      'grace_resets_used': graceResetsUsed,
    };
  }

  UserStats copyWith({
    int? streakCount,
    int? longestStreak,
    int? totalXp,
    String? lastReadDate,
    int? graceResetsUsed,
  }) {
    return UserStats(
      streakCount: streakCount ?? this.streakCount,
      longestStreak: longestStreak ?? this.longestStreak,
      totalXp: totalXp ?? this.totalXp,
      lastReadDate: lastReadDate ?? this.lastReadDate,
      graceResetsUsed: graceResetsUsed ?? this.graceResetsUsed,
    );
  }
}
