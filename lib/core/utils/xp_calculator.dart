import 'package:kindling/core/models/xp_level.dart';

/// Pure XP award and level calculation utilities.
///
/// Spec reference: [docs/technical_spec.md] §5.2–5.4.
abstract final class XPCalculator {
  /// Base XP for completing a Big Story session.
  static const int storySessionXp = 50;

  /// Bonus XP for a perfect (2/2) quiz score.
  static const int perfectQuizBonusXp = 25;

  /// Bonus XP for the first Big Story of the day.
  static const int firstStoryOfDayBonusXp = 10;

  /// Base XP for marking a Discipline chapter as read.
  static const int chapterReadXp = 30;

  /// Bonus XP for the first read of the day.
  static const int firstReadOfDayBonusXp = 10;

  /// Big Story completion XP for one session.
  ///
  /// [quizScore] is conceptually 0–2 (correct answers). Values outside this
  /// range are clamped into 0–2 before computing the perfect‑quiz bonus.
  static int storyCompletionXp({
    required int quizScore,
    required bool firstStoryOfDay,
  }) {
    final clampedQuizScore = quizScore.clamp(0, 2) as int;

    var xp = storySessionXp;

    if (clampedQuizScore == 2) {
      xp += perfectQuizBonusXp;
    }
    if (firstStoryOfDay) {
      xp += firstStoryOfDayBonusXp;
    }

    return xp;
  }

  /// Discipline chapter mark‑as‑read XP.
  static int chapterMarkReadXp({required bool firstReadOfDay}) {
    var xp = chapterReadXp;
    if (firstReadOfDay) {
      xp += firstReadOfDayBonusXp;
    }
    return xp;
  }

  /// XP level corresponding to [totalXp].
  ///
  /// Values below 0 are treated as 0.
  static XpLevel levelForTotalXp(int totalXp) {
    final xp = totalXp < 0 ? 0 : totalXp;

    if (xp < minXpForLevel(XpLevel.sojourner)) {
      return XpLevel.seeker;
    }
    if (xp < minXpForLevel(XpLevel.pilgrim)) {
      return XpLevel.sojourner;
    }
    if (xp < minXpForLevel(XpLevel.disciple)) {
      return XpLevel.pilgrim;
    }
    if (xp < minXpForLevel(XpLevel.servant)) {
      return XpLevel.disciple;
    }
    return XpLevel.servant;
  }

  /// XP threshold where [level] begins (Seeker=0, Sojourner=500, ... Servant=10000).
  static int minXpForLevel(XpLevel level) {
    switch (level) {
      case XpLevel.seeker:
        return 0;
      case XpLevel.sojourner:
        return 500;
      case XpLevel.pilgrim:
        return 1500;
      case XpLevel.disciple:
        return 4000;
      case XpLevel.servant:
        return 10000;
    }
  }

  /// Exclusive upper bound of [level]'s range; null for Servant (open‑ended).
  static int? maxXpExclusiveForLevel(XpLevel level) {
    switch (level) {
      case XpLevel.seeker:
        return 500;
      case XpLevel.sojourner:
        return 1500;
      case XpLevel.pilgrim:
        return 4000;
      case XpLevel.disciple:
        return 10000;
      case XpLevel.servant:
        return null;
    }
  }

  /// XP still needed to reach the next level; 0 if already [XpLevel.servant].
  static int xpToNextLevel(int totalXp) {
    final xp = totalXp < 0 ? 0 : totalXp;
    final level = levelForTotalXp(xp);
    final maxExclusive = maxXpExclusiveForLevel(level);

    if (maxExclusive == null) {
      return 0;
    }

    final remaining = maxExclusive - xp;
    return remaining <= 0 ? 0 : remaining;
  }

  /// Progress within current level toward next, in \[0.0, 1.0].
  ///
  /// [XpLevel.servant] always returns `1.0`.
  static double progressToNextLevel(int totalXp) {
    final xp = totalXp < 0 ? 0 : totalXp;
    final level = levelForTotalXp(xp);

    // Top tier is always "full".
    if (level == XpLevel.servant) {
      return 1.0;
    }

    final minXp = minXpForLevel(level);
    final maxExclusive = maxXpExclusiveForLevel(level)!;
    final span = (maxExclusive - minXp).toDouble();

    if (span <= 0) {
      return 0.0;
    }

    final rawProgress = (xp - minXp) / span;
    if (rawProgress <= 0) {
      return 0.0;
    }
    if (rawProgress >= 1) {
      return 1.0;
    }
    return rawProgress;
  }
}

