import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/xp_level.dart';
import 'package:kindling/core/utils/xp_calculator.dart';

void main() {
  group('XPCalculator.storyCompletionXp', () {
    test('awards base XP with no bonuses', () {
      final xp = XPCalculator.storyCompletionXp(
        quizScore: 0,
        firstStoryOfDay: false,
      );

      expect(xp, XPCalculator.storySessionXp);
    });

    test('awards perfect quiz bonus XP', () {
      final xp = XPCalculator.storyCompletionXp(
        quizScore: 2,
        firstStoryOfDay: false,
      );

      expect(
        xp,
        XPCalculator.storySessionXp + XPCalculator.perfectQuizBonusXp,
      );
    });

    test('awards first-of-day bonus XP', () {
      final xp = XPCalculator.storyCompletionXp(
        quizScore: 0,
        firstStoryOfDay: true,
      );

      expect(
        xp,
        XPCalculator.storySessionXp + XPCalculator.firstStoryOfDayBonusXp,
      );
    });

    test('awards combined perfect and first-of-day bonuses', () {
      final xp = XPCalculator.storyCompletionXp(
        quizScore: 2,
        firstStoryOfDay: true,
      );

      expect(
        xp,
        XPCalculator.storySessionXp +
            XPCalculator.perfectQuizBonusXp +
            XPCalculator.firstStoryOfDayBonusXp,
      );
    });

    test('clamps quizScore below 0 to 0', () {
      final xp = XPCalculator.storyCompletionXp(
        quizScore: -5,
        firstStoryOfDay: false,
      );

      expect(xp, XPCalculator.storySessionXp);
    });

    test('clamps quizScore above 2 to 2', () {
      final xp = XPCalculator.storyCompletionXp(
        quizScore: 10,
        firstStoryOfDay: false,
      );

      expect(
        xp,
        XPCalculator.storySessionXp + XPCalculator.perfectQuizBonusXp,
      );
    });
  });

  group('XPCalculator.chapterMarkReadXp', () {
    test('awards base XP for chapter read', () {
      final xp = XPCalculator.chapterMarkReadXp(firstReadOfDay: false);

      expect(xp, XPCalculator.chapterReadXp);
    });

    test('awards first-of-day bonus XP for chapter read', () {
      final xp = XPCalculator.chapterMarkReadXp(firstReadOfDay: true);

      expect(
        xp,
        XPCalculator.chapterReadXp +
            XPCalculator.firstReadOfDayBonusXp,
      );
    });
  });

  group('XPCalculator.level thresholds', () {
    test('levelForTotalXp matches spec boundaries', () {
      expect(XPCalculator.levelForTotalXp(0), XpLevel.seeker);
      expect(XPCalculator.levelForTotalXp(499), XpLevel.seeker);

      expect(XPCalculator.levelForTotalXp(500), XpLevel.sojourner);
      expect(XPCalculator.levelForTotalXp(1499), XpLevel.sojourner);

      expect(XPCalculator.levelForTotalXp(1500), XpLevel.pilgrim);
      expect(XPCalculator.levelForTotalXp(3999), XpLevel.pilgrim);

      expect(XPCalculator.levelForTotalXp(4000), XpLevel.disciple);
      expect(XPCalculator.levelForTotalXp(9999), XpLevel.disciple);

      expect(XPCalculator.levelForTotalXp(10000), XpLevel.servant);
      expect(XPCalculator.levelForTotalXp(25000), XpLevel.servant);
    });

    test('minXpForLevel and maxXpExclusiveForLevel match spec ranges', () {
      expect(XPCalculator.minXpForLevel(XpLevel.seeker), 0);
      expect(XPCalculator.maxXpExclusiveForLevel(XpLevel.seeker), 500);

      expect(XPCalculator.minXpForLevel(XpLevel.sojourner), 500);
      expect(XPCalculator.maxXpExclusiveForLevel(XpLevel.sojourner), 1500);

      expect(XPCalculator.minXpForLevel(XpLevel.pilgrim), 1500);
      expect(XPCalculator.maxXpExclusiveForLevel(XpLevel.pilgrim), 4000);

      expect(XPCalculator.minXpForLevel(XpLevel.disciple), 4000);
      expect(XPCalculator.maxXpExclusiveForLevel(XpLevel.disciple), 10000);

      expect(XPCalculator.minXpForLevel(XpLevel.servant), 10000);
      expect(XPCalculator.maxXpExclusiveForLevel(XpLevel.servant), isNull);
    });
  });

  group('XPCalculator.xpToNextLevel & progressToNextLevel', () {
    test('mid Seeker tier', () {
      const xp = 250; // halfway between 0 and 500

      expect(XPCalculator.levelForTotalXp(xp), XpLevel.seeker);
      expect(XPCalculator.xpToNextLevel(xp), 500 - xp);
      expect(
        XPCalculator.progressToNextLevel(xp),
        closeTo(0.5, 0.0001),
      );
    });

    test('mid Pilgrim tier', () {
      const xp = 2500; // between 1500 and 3999

      expect(XPCalculator.levelForTotalXp(xp), XpLevel.pilgrim);
      expect(XPCalculator.xpToNextLevel(xp), 4000 - xp);
      final expectedProgress =
          (xp - XPCalculator.minXpForLevel(XpLevel.pilgrim)) /
              (XPCalculator.maxXpExclusiveForLevel(XpLevel.pilgrim)! -
                  XPCalculator.minXpForLevel(XpLevel.pilgrim));

      expect(
        XPCalculator.progressToNextLevel(xp),
        closeTo(expectedProgress, 0.0001),
      );
    });

    test('Servant tier has no next level', () {
      const xpAtServant = 10000;
      const xpBeyondServant = 25000;

      expect(XPCalculator.levelForTotalXp(xpAtServant), XpLevel.servant);
      expect(XPCalculator.levelForTotalXp(xpBeyondServant), XpLevel.servant);

      expect(XPCalculator.xpToNextLevel(xpAtServant), 0);
      expect(XPCalculator.xpToNextLevel(xpBeyondServant), 0);

      expect(XPCalculator.progressToNextLevel(xpAtServant), 1.0);
      expect(XPCalculator.progressToNextLevel(xpBeyondServant), 1.0);
    });

    test('negative XP treated as 0 for level math', () {
      const xp = -100;

      expect(XPCalculator.levelForTotalXp(xp), XpLevel.seeker);
      expect(XPCalculator.xpToNextLevel(xp), 500);
      expect(XPCalculator.progressToNextLevel(xp), 0.0);
    });
  });

  group('XpLevelLabel.displayName', () {
    test('returns human-friendly labels', () {
      expect(XpLevel.seeker.displayName, 'Seeker');
      expect(XpLevel.sojourner.displayName, 'Sojourner');
      expect(XpLevel.pilgrim.displayName, 'Pilgrim');
      expect(XpLevel.disciple.displayName, 'Disciple');
      expect(XpLevel.servant.displayName, 'Servant');
    });
  });
}

