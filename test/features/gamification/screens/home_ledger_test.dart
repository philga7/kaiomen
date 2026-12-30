import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/widgets/ledger/hairline_progress.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/core/widgets/ledger/ledger_row.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

/// Friday, Dec 18 2026, mid-morning.
final _friday = DateTime(2026, 12, 18, 9, 30);

class _GenesisBible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 1;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: 'genesis',
      name: 'Genesis',
      testament: 'old',
      chapterCount: 50,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    // 450 words: about 3 minutes at 200 words a minute.
    final words = List.filled(450, 'word').join(' ');
    return BibleChapter(
      bookSlug: bookSlug,
      bookName: 'Genesis',
      number: chapter,
      verses: [BibleVerse(number: 1, text: words)],
    );
  }
}

LedgerEntry _entry(
  String date,
  LedgerEntryKind kind,
  String title, {
  int? xp,
  String? detail,
  int minute = 0,
}) => LedgerEntry(
  id: '$date-$title-$minute',
  date: date,
  kind: kind,
  title: title,
  detail: detail,
  xp: xp,
  recordedAt: DateTime.parse('${date}T10:${minute.toString().padLeft(2, '0')}'),
);

final _fullLedger = [
  _entry('2026-12-14', LedgerEntryKind.chapterRead, 'Mark 1', xp: 40),
  _entry('2026-12-15', LedgerEntryKind.chapterRead, 'Mark 2', xp: 40),
  _entry(
    '2026-12-16',
    LedgerEntryKind.quizScored,
    'The Arrival',
    xp: 45,
    detail: 'Quiz 2 of 2',
  ),
  _entry('2026-12-17', LedgerEntryKind.chapterRead, 'Genesis 1', xp: 10),
];

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<GoRouter> pumpHome(
    WidgetTester tester, {
    ThemeData? theme,
    SabbathDay? sabbath = SabbathDay.sunday,
    UserStats stats = const UserStats(
      streakCount: 4,
      longestStreak: 9,
      totalXp: 120,
      lastReadDate: '2026-12-17',
    ),
    List<LedgerEntry> ledger = const [],
    BigStoryProgress bigStory = const BigStoryProgress(),
    QuizResultRecord quizResults = const QuizResultRecord(),
    double width = 390,
    double height = 1400,
    double textScale = 1,
    bool guest = false,
    DateTime? now,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = InMemoryLocalStore(
      settings: UserSettings(onboardingComplete: true, sabbathDay: sabbath),
      stats: stats,
      bigStoryProgress: bigStory,
      quizResults: quizResults,
      currentBook: 'Genesis',
      currentChapter: 2,
    )..ledger.addAll(ledger);

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/story/:id',
          builder: (_, state) => Text('opened ${state.uri.path}'),
        ),
        GoRoute(
          path: '/chapter/:book/:chapter',
          builder: (_, state) => Text('opened ${state.uri.path}'),
        ),
        GoRoute(path: '/profile', builder: (_, _) => const Text('profile')),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bundledStoryOverride,
          bibleContentServiceProvider.overrideWithValue(_GenesisBible()),
          localStoreServiceProvider.overrideWithValue(store),
          isGuestUserProvider.overrideWithValue(guest),
          showHomeGuestNudgeProvider.overrideWithValue(guest),
          streakClockProvider.overrideWithValue(() => now ?? _friday),
        ],
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group('app bar and status line', () {
    testWidgets('wordmark in amberInk and the tier as an accent chip', (
      tester,
    ) async {
      await pumpHome(tester);

      final wordmark = tester.widget<Text>(find.text('Kaiomen'));
      expect(wordmark.style?.color, AppColors.amberInk);
      expect(wordmark.style?.fontStyle, FontStyle.italic);

      final chip = tester.widget<LabelChip>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(LabelChip),
        ),
      );
      expect(chip.label, 'Seeker');
      expect(chip.variant, LabelChipVariant.accent);

      final bar = tester.widget<AppBar>(find.byType(AppBar));
      expect(bar.bottom, isNull);
    });

    testWidgets('status line with the rest day', (tester) async {
      await pumpHome(tester);
      expect(find.text('FRI DEC 18 · DAY 4 · REST DAY SUN'), findsOneWidget);
    });

    testWidgets('status line says NO REST DAY when none is set', (
      tester,
    ) async {
      await pumpHome(tester, sabbath: null);
      expect(find.text('FRI DEC 18 · DAY 4 · NO REST DAY'), findsOneWidget);
    });

    testWidgets('status line leaves out DAY before the first read', (
      tester,
    ) async {
      await pumpHome(tester, stats: const UserStats());
      expect(find.text('FRI DEC 18 · REST DAY SUN'), findsOneWidget);
    });
  });

  group('TODAY panel', () {
    testWidgets('highlighted Big Story row with Start opens the story', (
      tester,
    ) async {
      final router = await pumpHome(tester);
      final panel = find.byKey(HomeScreen.todayPanelKey);

      expect(
        find.descendant(of: panel, matching: find.text('TODAY')),
        findsOneWidget,
      );
      final storyRow = find.ancestor(
        of: find.text('The Arrival'),
        matching: find.byType(LedgerRow),
      );
      expect(tester.widget<LedgerRow>(storyRow).highlighted, isTrue);
      expect(
        find.descendant(
          of: storyRow,
          matching: find.text('Story 1 of $liveStoryCount · 5 min'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: storyRow,
          matching: find.text('Part 1: The Protagonist'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: storyRow, matching: find.byType(FilledButton)),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/story/1');
    });

    testWidgets('Continue once a story is finished (KIN-127)', (tester) async {
      final router = await pumpHome(
        tester,
        bigStory: const BigStoryProgress(
          currentStoryIndex: 1,
          completedStories: [0],
          quizScores: {0: 0},
        ),
      );
      expect(find.text('Start'), findsNothing);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/story/2');
    });

    testWidgets('Continue for a quiz finished before progress was saved '
        '(KIN-127)', (tester) async {
      await pumpHome(
        tester,
        quizResults: const QuizResultRecord(
          byStory: {
            '1': StoryQuizResult(
              correctCount: 0,
              questionCount: 2,
              xpAwarded: 50,
            ),
          },
        ),
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Start'), findsNothing);
    });

    testWidgets('Start when the only quiz result is for an unknown story '
        '(KIN-127)', (tester) async {
      await pumpHome(
        tester,
        quizResults: const QuizResultRecord(
          byStory: {
            '999': StoryQuizResult(
              correctCount: 2,
              questionCount: 2,
              xpAwarded: 75,
            ),
          },
        ),
      );
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
    });

    testWidgets('Start while a story is read but its quiz is not finished '
        '(KIN-127)', (tester) async {
      await pumpHome(
        tester,
        ledger: [
          _entry('2026-12-16', LedgerEntryKind.storyCompleted, 'The Arrival'),
        ],
      );
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
    });

    testWidgets('Discipline row: minutes, next chapter and Read', (
      tester,
    ) async {
      final router = await pumpHome(tester);
      final row = find.ancestor(
        of: find.text('Genesis 2'),
        matching: find.byType(LedgerRow),
      );
      expect(tester.widget<LedgerRow>(row).highlighted, isFalse);
      expect(
        find.descendant(of: row, matching: find.text('3 min')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byType(OutlinedButton)),
        findsOneWidget,
      );

      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/chapter/genesis/2');
    });

    testWidgets('no gradient hero and no elevated cards', (tester) async {
      await pumpHome(tester);
      expect(find.byType(Card), findsNothing);
      final gradients = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .where(
            (box) =>
                box.decoration is BoxDecoration &&
                (box.decoration as BoxDecoration).gradient != null,
          );
      expect(gradients, isEmpty);
    });
  });

  group('STREAK panel', () {
    testWidgets('count, best and the Sun to Sat strip with REST', (
      tester,
    ) async {
      await pumpHome(tester, ledger: _fullLedger);
      final panel = find.byKey(HomeScreen.streakPanelKey);

      expect(
        find.descendant(of: panel, matching: find.text('4')),
        findsOneWidget,
      );
      expect(find.text('days in a row'), findsOneWidget);
      expect(find.text('best 9'), findsOneWidget);

      expect(find.bySemanticsLabel('Sunday, rest day'), findsOneWidget);
      expect(find.bySemanticsLabel('Monday, read'), findsOneWidget);
      expect(find.bySemanticsLabel('Thursday, read'), findsOneWidget);
      expect(find.bySemanticsLabel('Friday, today'), findsOneWidget);
      expect(find.bySemanticsLabel('Saturday'), findsOneWidget);
      expect(find.text('REST'), findsOneWidget);
    });

    testWidgets('no REST cell when no rest day is set', (tester) async {
      await pumpHome(tester, sabbath: null, ledger: _fullLedger);
      expect(find.text('REST'), findsNothing);
      expect(find.bySemanticsLabel('Sunday'), findsOneWidget);
    });

    testWidgets('a rest day today keeps REST inside a dashed outline', (
      tester,
    ) async {
      await pumpHome(tester, now: DateTime(2026, 12, 20, 9));
      expect(find.bySemanticsLabel('Sunday, rest day, today'), findsOneWidget);
      final dashed = find.ancestor(
        of: find.text('REST'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter.runtimeType.toString() == '_DashedOutlinePainter',
        ),
      );
      expect(dashed, findsOneWidget);
    });

    testWidgets('a read today fills the today cell', (tester) async {
      await pumpHome(
        tester,
        stats: const UserStats(
          streakCount: 5,
          longestStreak: 9,
          totalXp: 160,
          lastReadDate: '2026-12-18',
        ),
      );
      expect(find.bySemanticsLabel('Friday, read, today'), findsOneWidget);
    });

    testWidgets('XP line over a 4px gold hairline', (tester) async {
      await pumpHome(tester);
      final panel = find.byKey(HomeScreen.streakPanelKey);

      expect(find.text('120 XP · Seeker'), findsOneWidget);
      expect(find.text('380 to Sojourner'), findsOneWidget);
      final bar = tester.widget<HairlineProgress>(
        find.descendant(of: panel, matching: find.byType(HairlineProgress)),
      );
      expect(bar.tone, HairlineTone.gold);
      expect(bar.thickness, 4);
      expect(bar.value, closeTo(120 / 500, 0.001));
    });
  });

  group('YOUR LEDGER panel', () {
    testWidgets('the last 3 entries, newest first, +XP in amberInk', (
      tester,
    ) async {
      await pumpHome(tester, ledger: _fullLedger);
      final panel = find.byKey(HomeScreen.ledgerPanelKey);

      expect(
        find.descendant(of: panel, matching: find.text('YOUR LEDGER')),
        findsOneWidget,
      );
      final rows = find.descendant(of: panel, matching: find.byType(LedgerRow));
      expect(rows, findsNWidgets(3));
      expect(
        find.descendant(of: panel, matching: find.text('Thu Dec 17')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Genesis 1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: panel,
          matching: find.text('The Arrival · Quiz 2 of 2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Mark 1')),
        findsNothing,
      );

      final xp = tester.widget<Text>(
        find.descendant(of: panel, matching: find.text('+45 XP')),
      );
      expect(xp.style?.color, AppColors.amberInk);
    });

    testWidgets('All opens Profile', (tester) async {
      final router = await pumpHome(tester, ledger: _fullLedger);
      await tester.ensureVisible(find.text('All ›'));
      await tester.tap(find.text('All ›'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/profile');
    });

    testWidgets('an empty ledger shows one plain line', (tester) async {
      await pumpHome(tester);
      final panel = find.byKey(HomeScreen.ledgerPanelKey);
      expect(
        find.descendant(of: panel, matching: find.byType(LedgerRow)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: panel,
          matching: find.text(
            'Your reading history starts with your first chapter.',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('each line is its own semantics node, not one merged label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester, ledger: _fullLedger);

    for (final label in [
      'FRI DEC 18 · DAY 4 · REST DAY SUN',
      'TODAY',
      'Story 1 of $liveStoryCount · 5 min',
      'The Arrival',
      'Genesis 2',
      '120 XP · Seeker',
      '380 to Sojourner',
      'YOUR LEDGER',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(
      find.bySemanticsLabel(RegExp(r'^4\s+days in a row$')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(r'Thu Dec 17.*Genesis 1.*\+10 XP', dotAll: true),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('the guest nudge stays first, as a LedgerPanel', (tester) async {
    await pumpHome(tester, guest: true);
    final nudge = find.text('Keep your progress');
    expect(nudge, findsOneWidget);
    expect(
      find.ancestor(of: nudge, matching: find.byType(LedgerPanel)),
      findsOneWidget,
    );
    final nudgeTop = tester.getTopLeft(nudge).dy;
    expect(
      nudgeTop,
      lessThan(tester.getTopLeft(find.byKey(HomeScreen.todayPanelKey)).dy),
    );
  });

  testWidgets('dark mode draws the panels on the dark surface', (tester) async {
    await pumpHome(tester, theme: AppTheme.dark, ledger: _fullLedger);
    final frame = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byKey(HomeScreen.streakPanelKey),
            matching: find.byKey(LedgerPanel.frameKey),
          )
          .first,
    );
    expect((frame.decoration as BoxDecoration).color, AppColors.surfaceDark);
    final wordmark = tester.widget<Text>(find.text('Kaiomen'));
    expect(wordmark.style?.color, isNot(AppColors.amberInk));
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 375.0, 320.0]) {
    for (final dark in [false, true]) {
      testWidgets(
        'nothing overflows at ${width.toInt()}px (${dark ? 'dark' : 'light'})',
        (tester) async {
          await pumpHome(
            tester,
            width: width,
            theme: dark ? AppTheme.dark : AppTheme.light,
            ledger: [
              ..._fullLedger,
              _entry(
                '2026-12-17',
                LedgerEntryKind.quizScored,
                'A very long story title that keeps going',
                xp: 1075,
                detail: 'Quiz 2 of 2',
                minute: 30,
              ),
            ],
            stats: const UserStats(
              streakCount: 365,
              longestStreak: 1200,
              totalXp: 12345,
              lastReadDate: '2026-12-17',
            ),
            guest: true,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  group('narrow screens and large text (KIN-208)', () {
    final storyLedger = [
      _entry(
        '2026-12-17',
        LedgerEntryKind.storyCompleted,
        'Power to Forgive',
        xp: 0,
      ),
      _entry(
        '2026-12-17',
        LedgerEntryKind.quizScored,
        'Power to Forgive',
        xp: 75,
        detail: 'Quiz 2 of 2',
        minute: 10,
      ),
      _entry(
        '2026-12-17',
        LedgerEntryKind.quizScored,
        'The Storm',
        xp: 75,
        detail: 'Quiz 2 of 2',
        minute: 20,
      ),
    ];

    /// All of the text shows: no ellipsis, and no word split across lines.
    void expectWhole(
      WidgetTester tester,
      Finder finder, {
      bool checkWords = true,
    }) {
      final paragraphs = tester.renderObjectList<RenderParagraph>(finder);
      expect(paragraphs, isNotEmpty, reason: '$finder');
      for (final paragraph in paragraphs) {
        final text = paragraph.text.toPlainText();
        expect(paragraph.didExceedMaxLines, isFalse, reason: '"$text" is cut');
        if (!checkWords) continue;
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(paragraph.getMinIntrinsicWidth(double.infinity)),
          reason: '"$text" splits a word',
        );
      }
    }

    UserStats withXp(int xp) => UserStats(
      streakCount: 1,
      longestStreak: 1,
      totalXp: xp,
      lastReadDate: '2026-12-17',
    );

    for (final scale in [1.0, 2.0]) {
      for (final dark in [false, true]) {
        final mode = '${scale}x text, ${dark ? 'dark' : 'light'}';

        testWidgets('320px shows the streak and ledger panels whole ($mode)', (
          tester,
        ) async {
          await pumpHome(
            tester,
            width: 320,
            // The list builds only what is on screen, and the test font is
            // nearly twice as wide as the app's.
            height: 4000,
            textScale: scale,
            theme: dark ? AppTheme.dark : AppTheme.light,
            stats: withXp(750),
            ledger: storyLedger,
          );

          expectWhole(tester, find.text('750 XP · Sojourner'));
          expectWhole(tester, find.text('750 to Pilgrim'));
          // On one line at normal size, the test font is too wide for the date
          // column (72 of its 84px in Geist Mono) and for some title words.
          final stacked = scale > 1;
          if (stacked) expectWhole(tester, find.text('Thu Dec 17'));
          for (final title in [
            'The Storm · Quiz 2 of 2',
            'Power to Forgive · Quiz 2 of 2',
            'Power to Forgive',
          ]) {
            expectWhole(tester, find.text(title), checkWords: stacked);
          }
          expectWhole(tester, find.text('+75 XP'));
          expectWhole(tester, find.text('+0 XP'));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('320px shows the XP line whole for every tier (${scale}x)', (
        tester,
      ) async {
        for (final (xp, line, next) in [
          (120, '120 XP · Seeker', '380 to Sojourner'),
          (750, '750 XP · Sojourner', '750 to Pilgrim'),
          (1500, '1,500 XP · Pilgrim', '2500 to Disciple'),
          (4000, '4,000 XP · Disciple', '6000 to Servant'),
          (12345, '12,345 XP · Servant', null),
        ]) {
          await pumpHome(
            tester,
            width: 320,
            textScale: scale,
            stats: withXp(xp),
          );
          expectWhole(tester, find.text(line));
          if (next != null) expectWhole(tester, find.text(next));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('REST stays on one line inside its cell (${scale}x)', (
        tester,
      ) async {
        await pumpHome(tester, width: 320, textScale: scale);
        final rest = tester.renderObject<RenderParagraph>(find.text('REST'));
        expect(
          rest.getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 4),
          ),
          hasLength(1),
        );
        // Drawn size, after any shrinking.
        expect(tester.getRect(find.text('REST')).width, lessThanOrEqualTo(30));
      });
    }

    testWidgets('the next-level line moves under the XP line only when it '
        'does not fit beside it', (tester) async {
      await pumpHome(tester, width: 600, stats: withXp(750));
      final xp = find.text('750 XP · Sojourner');
      final next = find.text('750 to Pilgrim');
      final rule = tester.getRect(find.byType(HairlineProgress).first);
      expect(tester.getTopLeft(next).dy, tester.getTopLeft(xp).dy);
      expect(tester.getRect(xp).left, rule.left);
      // From the middle, as before.
      expect(tester.getRect(next).left, rule.center.dx + 4);
      await tester.pumpWidget(const SizedBox());

      await pumpHome(tester, width: 320, textScale: 2, stats: withXp(750));
      expect(
        tester.getTopLeft(next).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(xp).dy),
      );
      expect(tester.getRect(next).left, tester.getRect(xp).left);
    });
  });
}
