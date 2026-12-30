import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/sync/models/merge_progress.dart';
import 'package:kindling/features/sync/models/synced_progress.dart';

final today = DateTime(2026, 12, 26); // Saturday

SyncedProgress streak(int count, String? last, {int longest = 0, int xp = 0}) =>
    SyncedProgress(
      stats: UserStats(
        streakCount: count,
        lastReadDate: last,
        longestStreak: longest,
        totalXp: xp,
      ),
    );

SyncedProgress merge(
  SyncedProgress local,
  SyncedProgress remote, {
  SyncedProgress? base,
}) => mergeProgress(local: local, remote: remote, base: base, today: today);

StoryQuizResult quiz(int correct, int xp, {int? last}) => StoryQuizResult(
  correctCount: correct,
  questionCount: 2,
  xpAwarded: xp,
  lastAward: last,
);

String json(SyncedProgress p) => jsonEncode(p.toMap());

void main() {
  void expectStreak(SyncedProgress p, int count, String? last) {
    expect(p.stats.streakCount, count);
    expect(p.stats.lastReadDate, last);
  }

  group('streak, first sync', () {
    test('same day: the higher count', () {
      expectStreak(
        merge(streak(3, '2026-12-26'), streak(9, '2026-12-26')),
        9,
        '2026-12-26',
      );
    });
    test('read on the other device yesterday, here today: it continues', () {
      expectStreak(
        merge(streak(1, '2026-12-26'), streak(30, '2026-12-25')),
        31,
        '2026-12-26',
      );
      expectStreak(
        merge(streak(30, '2026-12-25'), streak(1, '2026-12-26')),
        31,
        '2026-12-26',
      );
    });
    test('an old long streak is not brought back', () {
      final p = merge(
        streak(2, '2026-12-26'),
        streak(30, '2026-11-01', longest: 30),
      );
      expectStreak(p, 2, '2026-12-26');
      expect(p.stats.longestStreak, 30);
    });
    test('the rest day between them does not break it', () {
      // Sat 19, rest Sun 20, Mon 21.
      expectStreak(
        merge(streak(1, '2026-12-21'), streak(5, '2026-12-19')),
        6,
        '2026-12-21',
      );
    });
    test('nothing on one side', () {
      expectStreak(
        merge(streak(0, null), streak(4, '2026-12-25')),
        4,
        '2026-12-25',
      );
      expectStreak(
        merge(streak(4, '2026-12-25'), streak(0, null)),
        4,
        '2026-12-25',
      );
    });
    test('a far-future date loses', () {
      expectStreak(
        merge(streak(4, '2026-12-25'), streak(9, '2027-06-01')),
        4,
        '2026-12-25',
      );
    });
  });

  group('streak, bad dates and rest days', () {
    test('a day up to 2 ahead counts, 3 ahead is ignored', () {
      expectStreak(
        merge(streak(4, '2026-12-26'), streak(9, '2026-12-28')),
        9,
        '2026-12-28',
      );
      expectStreak(
        merge(streak(4, '2026-12-26'), streak(9, '2026-12-29')),
        4,
        '2026-12-26',
      );
    });
    test('a far-future date loses even when only that side changed', () {
      final base = streak(4, '2026-12-25');
      final bad = streak(9, '2027-06-01');
      expectStreak(merge(bad, base, base: base), 4, '2026-12-25');
      expectStreak(merge(base, bad, base: base), 4, '2026-12-25');
    });
    test(
      'no usable date on either side: the higher count, on both devices',
      () {
        final a = streak(4, '2027-05-01');
        final b = streak(9, '2027-06-01');
        expectStreak(merge(a, b), 9, '2027-06-01');
        expectStreak(merge(b, a), 9, '2027-06-01');
        expectStreak(merge(b, streak(0, null)), 9, '2027-06-01');
        expectStreak(merge(streak(3, 'soon'), streak(3, null)), 3, 'soon');
        expectStreak(merge(streak(3, null), streak(3, 'soon')), 3, 'soon');
      },
    );
    test('an account that lost its stats does not wipe the streak', () {
      final base = streak(4, '2026-12-25');
      expectStreak(
        merge(base, const SyncedProgress(), base: base),
        4,
        '2026-12-25',
      );
    });
    test('reading on the rest day does not hide a missed day before it', () {
      // Fri 18 there. Sat 19 missed, then Sun 20 (the rest day) here.
      final there = streak(30, '2026-12-18', longest: 30);
      final here = streak(1, '2026-12-20');
      for (final p in [merge(here, there), merge(there, here)]) {
        expectStreak(p, 1, '2026-12-20');
        expect(p.stats.longestStreak, 30);
      }
    });
    test('a reading on the rest day counts', () {
      final there = streak(30, '2026-12-19');
      final here = streak(1, '2026-12-20');
      expectStreak(merge(here, there), 31, '2026-12-20');
      expectStreak(merge(there, here), 31, '2026-12-20');
    });
    test('an account with a damaged count does not wipe the streak', () {
      final base = streak(30, '2026-12-25');
      final damaged = SyncedProgress.fromMap({
        'stats': {'streak_count': 'nine', 'last_read_date': '2026-12-26'},
      });
      expectStreak(merge(base, damaged), 30, '2026-12-25');
      expectStreak(merge(base, damaged, base: base), 30, '2026-12-25');
    });
    test('different rest days: the same streak whichever device merges', () {
      // Read Sat 19 there and Mon 21 here. Only one side rests on Sunday.
      SyncedProgress on(SabbathDay? day, SyncedProgress p) => SyncedProgress(
        stats: p.stats,
        settings: UserSettings(sabbathDay: day),
      );
      final a = on(SabbathDay.sunday, streak(1, '2026-12-21'));
      final b = on(null, streak(5, '2026-12-19'));
      expectStreak(merge(a, b), 6, '2026-12-21');
      expectStreak(merge(b, a), 6, '2026-12-21');
    });
    test('without a rest day the missed Sunday breaks it', () {
      SyncedProgress noRest(SyncedProgress p) => SyncedProgress(
        stats: p.stats,
        settings: const UserSettings(sabbathDay: null),
      );
      expectStreak(
        merge(noRest(streak(1, '2026-12-21')), noRest(streak(5, '2026-12-19'))),
        1,
        '2026-12-21',
      );
    });
  });

  group('streak, later syncs', () {
    test(
      'both moved: they join when the later one covers the days between',
      () {
        final base = streak(10, '2026-12-22');
        final there = streak(12, '2026-12-24');
        expectStreak(
          merge(streak(2, '2026-12-26'), there, base: base),
          14,
          '2026-12-26',
        );
        expectStreak(
          merge(there, streak(2, '2026-12-26'), base: base),
          14,
          '2026-12-26',
        );
        expectStreak(
          merge(streak(1, '2026-12-26'), there, base: base),
          1,
          '2026-12-26',
        );
      },
    );
    test('only this device moved: a fresh start stays a fresh start', () {
      final base = streak(30, '2026-12-24', longest: 30);
      expectStreak(
        merge(streak(1, '2026-12-26'), base, base: base),
        1,
        '2026-12-26',
      );
    });
    test('Grace Reset here is not counted as a day read', () {
      final base = streak(30, '2026-12-24');
      expectStreak(
        merge(streak(31, '2026-12-26'), base, base: base),
        31,
        '2026-12-26',
      );
    });
    test('only the account moved: this device takes it', () {
      final base = streak(3, '2026-12-24');
      expectStreak(
        merge(base, streak(5, '2026-12-26'), base: base),
        5,
        '2026-12-26',
      );
    });
  });

  group('streak, a slow clock that was corrected', () {
    // A chapter read while the clock was days behind moves the date back.
    final base = streak(12, '2026-12-25');
    final slow = streak(12, '2026-12-16');

    test('only that device changed: the account keeps its streak', () {
      expectStreak(merge(slow, base, base: base), 12, '2026-12-25');
    });

    test('several days read on the slow clock change nothing either', () {
      expectStreak(
        merge(streak(14, '2026-12-18'), base, base: base),
        12,
        '2026-12-25',
      );
    });

    test('the other device has read since: its streak, no longer', () {
      final account = streak(13, '2026-12-26');
      final merged = merge(slow, account, base: base);
      expectStreak(merged, 13, '2026-12-26');
      // The other device then has nothing to change.
      expect(json(merge(account, merged, base: account)), json(merged));
    });

    // A clock that was ahead is the other way round: KIN-158 moves the date
    // back to repair it, and that must not be undone.
    test('a date the other device repaired is not brought back', () {
      final ahead = streak(13, '2026-12-28');
      expectStreak(
        merge(ahead, streak(15, '2026-12-26'), base: ahead),
        15,
        '2026-12-26',
      );
      // Also when this device's clock is still ahead.
      expectStreak(
        mergeProgress(
          local: ahead,
          remote: streak(12, '2026-12-23'),
          base: ahead,
          today: DateTime(2026, 12, 28),
        ),
        12,
        '2026-12-23',
      );
    });

    test('a date this device repaired is kept', () {
      expectStreak(
        merge(
          streak(13, '2026-12-26'),
          streak(12, '2026-12-28'),
          base: streak(12, '2026-12-28'),
        ),
        13,
        '2026-12-26',
      );
    });

    test('a synced date too far ahead does not count as the later one', () {
      final bad = streak(12, '2027-03-01');
      final fixed = streak(12, '2026-12-26');
      expectStreak(merge(fixed, bad, base: bad), 12, '2026-12-26');
      expectStreak(merge(bad, fixed, base: bad), 12, '2026-12-26');
    });

    test('XP and chapters read on the slow clock are kept', () {
      final p = merge(
        streak(12, '2026-12-16', xp: 90),
        streak(12, '2026-12-25', xp: 40),
        base: streak(12, '2026-12-25', xp: 40),
      );
      expect(p.stats.totalXp, 90);
      expectStreak(p, 12, '2026-12-25');
    });
  });

  test('XP from different stories adds up, the same story is paid once', () {
    final a = SyncedProgress(
      stats: const UserStats(totalXp: 125),
      quizResults: QuizResultRecord(
        byStory: {'1': quiz(2, 75), '2': quiz(1, 50)},
      ),
    );
    final b = SyncedProgress(
      stats: const UserStats(totalXp: 125),
      quizResults: QuizResultRecord(
        byStory: {'1': quiz(1, 50), '3': quiz(2, 75)},
      ),
    );
    final p = merge(a, b);
    expect(p.stats.totalXp, 200);
    expect(p.quizResults['1']!.correctCount, 2);
    expect(p.quizResults['1']!.xpAwarded, 75);
  });

  test(
    'total XP is the highest of this device, the account and the quizzes',
    () {
      SyncedProgress xp(int total, [int paid = 0]) => SyncedProgress(
        stats: UserStats(totalXp: total),
        quizResults: QuizResultRecord(
          byStory: {if (paid > 0) '1': quiz(2, paid)},
        ),
      );
      expect(merge(xp(300, 75), xp(100)).stats.totalXp, 300);
      expect(merge(xp(100), xp(300, 75)).stats.totalXp, 300);
      expect(merge(xp(0, 75), xp(50)).stats.totalXp, 75);
    },
  );

  test('longest streak and Grace Resets: the higher, from either side', () {
    const a = SyncedProgress(
      stats: UserStats(longestStreak: 40, graceResetsUsed: 1),
    );
    const b = SyncedProgress(
      stats: UserStats(longestStreak: 12, graceResetsUsed: 3),
    );
    for (final p in [
      merge(a, b),
      merge(b, a),
      merge(a, b, base: b),
      merge(a, b, base: a),
    ]) {
      expect(p.stats.longestStreak, 40);
      expect(p.stats.graceResetsUsed, 3);
    }
  });

  test('two streaks that join can set a new longest streak', () {
    final p = merge(
      streak(1, '2026-12-26', longest: 5),
      streak(30, '2026-12-25', longest: 30),
    );
    expect(p.stats.longestStreak, 31);
  });

  group('quiz results', () {
    SyncedProgress one(StoryQuizResult r) =>
        SyncedProgress(quizResults: QuizResultRecord(byStory: {'1': r}));
    StoryQuizResult result(int correct, int of, int xp, [int? last]) =>
        StoryQuizResult(
          correctCount: correct,
          questionCount: of,
          xpAwarded: xp,
          lastAward: last,
        );

    test('best score and highest XP can come from different sides', () {
      for (final p in [
        merge(one(quiz(2, 50)), one(quiz(1, 75))),
        merge(one(quiz(1, 75)), one(quiz(2, 50))),
      ]) {
        expect(p.quizResults['1']!.correctCount, 2);
        expect(p.quizResults['1']!.questionCount, 2);
        expect(p.quizResults['1']!.xpAwarded, 75);
      }
    });
    test('the same count: a perfect score is best, on both devices', () {
      final perfect = one(result(2, 2, 75));
      final partial = one(result(2, 3, 50));
      expect(merge(perfect, partial).quizResults['1']!.perfect, isTrue);
      expect(merge(partial, perfect).quizResults['1']!.perfect, isTrue);
    });
    test('the same count, neither perfect: the longer quiz', () {
      final short = one(result(1, 2, 50));
      final long = one(result(1, 3, 50));
      expect(merge(short, long).quizResults['1']!.questionCount, 3);
      expect(merge(long, short).quizResults['1']!.questionCount, 3);
    });
    test('the latest award follows the side that changed', () {
      final base = one(result(2, 2, 75, 75));
      final retaken = one(result(2, 2, 75, 0));
      expect(merge(base, retaken, base: base).quizResults['1']!.lastAward, 0);
      expect(merge(retaken, base, base: base).quizResults['1']!.lastAward, 0);
      expect(merge(base, retaken).quizResults['1']!.lastAward, 75);
    });
  });

  test('chapters and stories finished on either side are all kept', () {
    const a = SyncedProgress(
      bigStory: BigStoryProgress(
        currentStoryIndex: 3,
        completedStories: [0, 2],
        quizScores: {0: 1, 2: 2},
      ),
      discipline: DisciplineProgress(completedChapters: ['Mark_1', 'Mark_2']),
    );
    const b = SyncedProgress(
      bigStory: BigStoryProgress(
        currentStoryIndex: 2,
        completedStories: [0, 1],
        quizScores: {0: 2, 1: 0},
      ),
      discipline: DisciplineProgress(completedChapters: ['Mark_2', 'John_3']),
    );
    for (final p in [
      merge(a, b),
      merge(b, a),
      merge(a, b, base: a),
      merge(a, b, base: b),
    ]) {
      expect(p.bigStory.completedStories, [0, 1, 2]);
      expect(p.bigStory.currentStoryIndex, 3);
      expect(p.bigStory.quizScores, {0: 2, 1: 0, 2: 2});
      expect(
        p.discipline.completedChapters,
        unorderedEquals(['Mark_1', 'Mark_2', 'John_3']),
      );
    }
  });

  test(
    'chapters and stories are only added to, even if one side lost some',
    () {
      final full = SyncedProgress(
        bigStory: const BigStoryProgress(
          currentStoryIndex: 2,
          completedStories: [0, 1],
          quizScores: {0: 2, 1: 1},
        ),
        discipline: const DisciplineProgress(
          completedChapters: ['Mark_1', 'Mark_2'],
        ),
      );
      final p = merge(const SyncedProgress(), full, base: full);
      expect(p.bigStory.completedStories, [0, 1]);
      expect(p.bigStory.currentStoryIndex, 2);
      expect(p.discipline.completedChapters, ['Mark_1', 'Mark_2']);
    },
  );

  group('place and settings', () {
    SyncedProgress at(
      int chapter,
      SabbathDay? day, {
      List<String> done = const ['Mark_1'],
    }) => SyncedProgress(
      discipline: DisciplineProgress(
        currentBook: 'Mark',
        currentChapter: chapter,
        completedChapters: done,
      ),
      settings: UserSettings(sabbathDay: day),
    );
    test('first sync: the account wins', () {
      final p = merge(at(2, SabbathDay.sunday), at(9, null));
      expect(p.discipline.currentChapter, 9);
      expect(p.settings.sabbathDay, isNull);
    });
    test('first sync with a new account keeps this device\'s place', () {
      final p = merge(
        at(2, SabbathDay.sunday),
        at(1, SabbathDay.sunday, done: const []),
      );
      expect(p.discipline.currentChapter, 2);
    });
    test('an account that lost its reading does not move the place', () {
      final base = at(5, SabbathDay.sunday);
      final p = merge(base, const SyncedProgress(), base: base);
      expect(p.discipline.currentBook, 'Mark');
      expect(p.discipline.currentChapter, 5);
    });
    test('later: only the book changed here', () {
      final base = at(1, SabbathDay.sunday);
      const here = SyncedProgress(
        discipline: DisciplineProgress(
          currentBook: 'Luke',
          currentChapter: 1,
          completedChapters: ['Mark_1'],
        ),
      );
      expect(merge(here, base, base: base).discipline.currentBook, 'Luke');
      expect(merge(base, here, base: base).discipline.currentBook, 'Luke');
    });
    test('later: the side that changed wins, this device if both did', () {
      final base = at(2, SabbathDay.sunday);
      expect(merge(base, at(4, null), base: base).discipline.currentChapter, 4);
      expect(merge(base, at(4, null), base: base).settings.sabbathDay, isNull);
      expect(
        merge(at(3, SabbathDay.friday), base, base: base).settings.sabbathDay,
        SabbathDay.friday,
      );
      expect(
        merge(
          at(3, SabbathDay.friday),
          at(4, null),
          base: base,
        ).discipline.currentChapter,
        3,
      );
    });
    test('every synced setting and the plan follow the same rule', () {
      SyncedProgress set(
        SabbathDay? day,
        ReadingPlan plan,
        ThemePreference theme,
        String time,
        DisciplinePlan active,
      ) => SyncedProgress(
        settings: UserSettings(
          sabbathDay: day,
          readingPlan: plan,
          theme: theme,
          notificationTime: time,
        ),
        discipline: DisciplineProgress(activePlan: active),
      );
      final a = set(
        SabbathDay.friday,
        ReadingPlan.discipline,
        ThemePreference.dark,
        '08:00',
        DisciplinePlan.chronological,
      );
      final b = set(
        null,
        ReadingPlan.bigStory,
        ThemePreference.light,
        '21:30',
        DisciplinePlan.canonical,
      );
      final other = set(
        SabbathDay.monday,
        ReadingPlan.bigStory,
        ThemePreference.system,
        '06:00',
        DisciplinePlan.canonical,
      );
      void expectSame(SyncedProgress p, SyncedProgress want) {
        expect(p.toMap()['settings'], want.toMap()['settings']);
        expect(p.discipline.activePlan, want.discipline.activePlan);
      }

      expectSame(merge(a, b), b);
      expectSame(merge(b, a), a);
      expectSame(merge(a, b, base: a), b);
      expectSame(merge(a, b, base: b), a);
      expectSame(merge(a, other, base: b), a);
    });
    test('two settings changed on different devices are both kept', () {
      const base = SyncedProgress();
      final p = merge(
        const SyncedProgress(
          settings: UserSettings(theme: ThemePreference.dark),
        ),
        const SyncedProgress(settings: UserSettings(notificationTime: '21:30')),
        base: base,
      );
      expect(p.settings.theme, ThemePreference.dark);
      expect(p.settings.notificationTime, '21:30');
    });
    test('device-only settings never move', () {
      final p = merge(
        const SyncedProgress(
          settings: UserSettings(
            analyticsEnabled: false,
            onboardingComplete: true,
          ),
        ),
        const SyncedProgress(),
      );
      expect(p.settings.analyticsEnabled, isFalse);
      expect(p.settings.onboardingComplete, isTrue);
      expect(
        (p.toMap()['settings'] as Map).keys,
        unorderedEquals(SyncedProgress.settingsKeys),
      );
    });
  });

  group('a damaged map from the server', () {
    final defaults = json(const SyncedProgress());
    const sections = [
      'stats',
      'settings',
      'big_story_progress',
      'discipline_progress',
      'quiz_results',
    ];

    test('missing or wrong-typed sections read as defaults', () {
      expect(json(SyncedProgress.fromMap(const {})), defaults);
      for (final bad in <Object?>[
        null,
        'x',
        7,
        true,
        const [1],
        const {1: 2},
      ]) {
        expect(
          json(SyncedProgress.fromMap({for (final s in sections) s: bad})),
          defaults,
        );
      }
    });
    test('wrong-typed fields read as defaults, the good ones are kept', () {
      final whole = const SyncedProgress().toMap();
      for (final bad in <Object?>[
        null,
        double.nan,
        const {'a': 1},
        const [null],
      ]) {
        final map = {
          for (final s in sections)
            s: {
              for (final field in (whole[s]! as Map<String, dynamic>).keys)
                field: bad,
            },
        };
        expect(json(SyncedProgress.fromMap(map)), defaults);
      }
      final p = SyncedProgress.fromMap({
        'stats': {'streak_count': 'nine', 'total_xp': 75.0},
        'quiz_results': {
          'by_story': {
            '1': 'bad',
            '2': {'correct_count': 2, 'xp_awarded': 'x'},
          },
        },
        'discipline_progress': {
          'completed_chapters': ['Mark_1', 4],
          'current_chapter': '2',
        },
      });
      expect(p.stats.streakCount, 0);
      expect(p.stats.totalXp, 75);
      expect(p.quizResults.byStory.keys, ['2']);
      expect(p.quizResults['2']!.xpAwarded, 0);
      expect(p.discipline.completedChapters, ['Mark_1']);
      expect(p.discipline.currentChapter, 1);
    });
    test('merging one keeps what this device has earned', () {
      final here = SyncedProgress(
        stats: const UserStats(
          streakCount: 4,
          longestStreak: 9,
          totalXp: 75,
          lastReadDate: '2026-12-25',
        ),
        bigStory: const BigStoryProgress(
          currentStoryIndex: 1,
          completedStories: [0],
          quizScores: {0: 2},
        ),
        discipline: const DisciplineProgress(
          currentBook: 'Mark',
          currentChapter: 2,
          completedChapters: ['Mark_1'],
        ),
        quizResults: QuizResultRecord(byStory: {'1': quiz(2, 75)}),
      );
      final broken = SyncedProgress.fromMap({for (final s in sections) s: 'x'});
      expect(json(merge(here, broken)), json(here));
    });
  });

  test(
    'random pairs: repeating the merge changes nothing, both devices agree',
    () {
      final random = Random(1);
      SyncedProgress any() {
        final quizzes = {
          for (var s = 1; s < 6; s++)
            if (random.nextBool())
              '$s': quiz(
                random.nextInt(3),
                random.nextBool() ? 50 : 75,
                last: random.nextBool() ? 0 : null,
              ),
        };
        final count = random.nextInt(12);
        return SyncedProgress(
          stats: UserStats(
            streakCount: count,
            longestStreak: count,
            lastReadDate: count == 0
                ? null
                : '2026-12-${10 + random.nextInt(17)}',
            totalXp: quizzes.values.fold(0, (sum, r) => sum + r.xpAwarded),
          ),
          quizResults: QuizResultRecord(byStory: quizzes),
          settings: UserSettings(
            sabbathDay: random.nextBool()
                ? SabbathDay.sunday
                : sabbathDayFromStorage(random.nextInt(8) - 1),
          ),
          bigStory: BigStoryProgress(
            completedStories: [
              for (var s = 4; s >= 0; s--)
                if (random.nextBool()) s,
            ],
          ),
          discipline: DisciplineProgress(
            currentChapter: 1 + random.nextInt(9),
            completedChapters: [
              for (var c = 1; c < 9; c++)
                if (random.nextBool()) 'Mark_$c',
            ],
          ),
        );
      }

      for (var i = 0; i < 2000; i++) {
        final a = any(), b = any();
        final onA = merge(a, b);
        expect(json(merge(onA, onA, base: onA)), json(onA));
        // The account saved it, then this device stopped before it could.
        expect(merge(a, onA).stats.toMap(), onA.stats.toMap());
        // The account still has its older copy.
        expect(merge(onA, b, base: b).stats.toMap(), onA.stats.toMap());
        // A saves, B syncs and saves, A syncs: all three now hold the same.
        final onB = merge(b, onA);
        final settled = merge(onA, onB, base: onA);
        expect(json(settled), json(onB));
        expect(json(merge(onB, settled, base: onB)), json(onB));
        final flipped = merge(b, a);
        expect(flipped.stats.toMap(), onA.stats.toMap());
        expect(
          flipped.discipline.completedChapters.toSet(),
          onA.discipline.completedChapters.toSet(),
        );
        expect(
          json(
            SyncedProgress.fromMap(
              jsonDecode(json(onA)) as Map<String, dynamic>,
            ),
          ),
          json(onA),
        );
      }
    },
  );
}
