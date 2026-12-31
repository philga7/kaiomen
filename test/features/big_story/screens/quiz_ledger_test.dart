import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/core/widgets/ledger/now_box.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

const _kindMessage =
    "Not quite — that's okay! Every answer is a chance to learn.";
const _alreadyEarned = "Already earned. This retake didn't add XP.";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    group('Ledger quiz, $mode (KIN-172)', () {
      testWidgets('header: close, mono kicker with story title, position, '
          'rule', (tester) async {
        await _pump(tester, dark: dark);

        expect(find.byTooltip('Close'), findsOneWidget);
        expect(find.text('DAILY QUIZ · THE ARRIVAL'), findsOneWidget);
        expect(find.text('1 of 2'), findsOneWidget);

        final rule = tester.widget<DecoratedBox>(
          find.byKey(QuizScreen.headerRuleKey),
        );
        final border = (rule.decoration as BoxDecoration).border as Border;
        final colors = _colors(tester);
        expect(border.bottom.width, 1);
        expect(border.bottom.color, colors.rule);
      });

      testWidgets('progress: one 3px segment per question, amber when done '
          'or current', (tester) async {
        await _pump(tester, dark: dark);
        final colors = _colors(tester);

        expect(_segmentColor(tester, 0), AppColors.amber);
        // Dark tracks are the control color (KIN-47).
        expect(
          _segmentColor(tester, 1),
          dark ? AppColors.controlDark : colors.rule,
        );
        expect(tester.getSize(find.byKey(QuizScreen.segmentKey(0))).height, 3);

        await _answer(tester, 'The Spirit, like a dove');
        await _next(tester);
        expect(find.text('2 of 2'), findsOneWidget);
        expect(_segmentColor(tester, 0), AppColors.amber);
        expect(_segmentColor(tester, 1), AppColors.amber);
      });

      testWidgets('question is Lora; reference is mono uppercase', (
        tester,
      ) async {
        await _pump(tester, dark: dark);

        final question = tester.widget<Text>(
          find.text('What came down on Jesus after he was baptized?'),
        );
        expect(question.style?.fontFamily, contains('Lora'));

        final reference = tester.widget<Text>(find.text('MARK 1:10'));
        expect(reference.style?.fontFamily, contains('GeistMono'));
      });

      testWidgets('answers: one panel of divided rows with letter chips, '
          'each at least 52px tall', (tester) async {
        await _pump(tester, dark: dark);

        expect(find.byType(LedgerPanel), findsOneWidget);
        for (final (letter, text) in [
          ('A', 'The Spirit, like a dove'),
          ('B', 'Fire'),
          ('C', 'Rain'),
          ('D', 'An angel'),
        ]) {
          final row = find.byKey(QuizScreen.answerRowKey(letter));
          expect(
            find.descendant(of: row, matching: find.text(text)),
            findsOneWidget,
          );
          expect(_chip(tester, row, letter).variant, LabelChipVariant.neutral);
          expect(tester.getSize(row).height, greaterThanOrEqualTo(52));
        }
        // Rows after the first carry a 1px top rule.
        expect(_rowTopRule(tester, 'A'), BorderSide.none);
        expect(_rowTopRule(tester, 'B').color, _colors(tester).rule);
      });

      testWidgets('correct: tinted row, green letter chip, CORRECT chip, '
          'WHY box, first-try XP line', (tester) async {
        await _pump(tester, dark: dark);
        final colors = _colors(tester);

        await _answer(tester, 'The Spirit, like a dove');

        final row = find.byKey(QuizScreen.answerRowKey('A'));
        expect(_rowColor(tester, 'A'), colors.amberWash);
        expect(_chip(tester, row, 'A').variant, LabelChipVariant.positive);
        expect(
          _chip(tester, row, 'Correct').variant,
          LabelChipVariant.positive,
        );
        expect(find.text('CORRECT'), findsOneWidget);
        expect(find.text('NOT QUITE'), findsNothing);
        expect(find.text(_kindMessage), findsNothing);

        final why = tester.widget<NowBox>(find.byType(NowBox));
        expect(why.kicker, 'Why');
        expect(
          why.text,
          '“he saw the heavens parting and the Spirit descending on '
          'him like a dove” (Mark 1:10)',
        );
        expect(why.textStyle?.fontStyle, FontStyle.italic);
        expect(why.textStyle?.fontFamily, contains('Lora'));

        expect(find.text('Up to +75 XP · first try'), findsOneWidget);
        expect(find.text('Next question'), findsOneWidget);
      });

      testWidgets('wrong: NOT QUITE chip with the kind message, and the '
          'right answer still marked CORRECT', (tester) async {
        await _pump(tester, dark: dark);

        await _answer(tester, 'Fire');

        final wrong = find.byKey(QuizScreen.answerRowKey('B'));
        expect(
          _chip(tester, wrong, 'Not quite').variant,
          LabelChipVariant.caution,
        );
        expect(_chip(tester, wrong, 'B').variant, LabelChipVariant.caution);
        expect(
          find.descendant(of: wrong, matching: find.text(_kindMessage)),
          findsOneWidget,
        );
        final right = find.byKey(QuizScreen.answerRowKey('A'));
        expect(
          _chip(tester, right, 'Correct').variant,
          LabelChipVariant.positive,
        );
        expect(find.byType(NowBox), findsOneWidget);
        // A wrong first answer can no longer earn the perfect bonus.
        expect(find.text('Up to +50 XP · first try'), findsOneWidget);
      });

      testWidgets('last question: Finish quiz, exact XP, then completion', (
        tester,
      ) async {
        final store = _store();
        final router = await _pump(tester, dark: dark, store: store);

        await _answer(tester, 'The Spirit, like a dove');
        await _next(tester);
        expect(find.text('2 of 2'), findsOneWidget);
        expect(
          find.text('What did Simon and Andrew do when Jesus called them?'),
          findsOneWidget,
        );
        expect(find.text('Finish quiz'), findsNothing);

        await _answer(tester, 'Left their nets and followed him');
        expect(find.text('+75 XP · first try'), findsOneWidget);
        expect(find.text('Next question'), findsNothing);
        await tester.tap(find.text('Finish quiz'));
        await tester.pumpAndSettle();

        expect(router.state.uri.path, '/completion/1');
        expect(store.readStats().totalXp, 75);
      });

      testWidgets('retake with nothing left to earn shows the already-earned '
          'line', (tester) async {
        final store = _store(
          results: const QuizResultRecord(
            byStory: {
              '1': StoryQuizResult(
                correctCount: 2,
                questionCount: 2,
                xpAwarded: 75,
                lastAward: 75,
              ),
            },
          ),
        );
        await _pump(tester, dark: dark, store: store);

        await _answer(tester, 'The Spirit, like a dove');
        expect(find.text(_alreadyEarned), findsOneWidget);
        expect(find.textContaining('first try'), findsNothing);
      });

      testWidgets('retake that can still earn the bonus says so', (
        tester,
      ) async {
        final store = _store(
          results: const QuizResultRecord(
            byStory: {
              '1': StoryQuizResult(
                correctCount: 1,
                questionCount: 2,
                xpAwarded: 50,
                lastAward: 50,
              ),
            },
          ),
        );
        await _pump(tester, dark: dark, store: store);

        await _answer(tester, 'The Spirit, like a dove');
        expect(find.text('Up to +25 XP · retake'), findsOneWidget);
      });
    });
  }

  testWidgets('reduced motion: pressing a row does not scale it (KIN-42)', (
    tester,
  ) async {
    await _pump(tester, dark: false, disableAnimations: true);

    AnimatedScale scaleOf(String text) => tester.widget<AnimatedScale>(
      find.ancestor(of: find.text(text), matching: find.byType(AnimatedScale)),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('The Spirit, like a dove')),
    );
    await tester.pump(kPressTimeout);
    expect(scaleOf('The Spirit, like a dove').scale, 1.0);
    expect(scaleOf('The Spirit, like a dove').duration, Duration.zero);
    await gesture.up();
    await tester.pumpAndSettle();
  });
}

KindlingColors _colors(WidgetTester tester) =>
    KindlingColors.of(tester.element(find.byType(QuizScreen)));

Color? _segmentColor(WidgetTester tester, int index) =>
    tester.widget<ColoredBox>(find.byKey(QuizScreen.segmentKey(index))).color;

LabelChip _chip(WidgetTester tester, Finder row, String label) {
  return tester.widget<LabelChip>(
    find.descendant(
      of: row,
      matching: find.byWidgetPredicate(
        (w) => w is LabelChip && w.label == label,
      ),
    ),
  );
}

BoxDecoration _rowDecoration(WidgetTester tester, String letter) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byKey(QuizScreen.answerRowKey(letter)),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return container.decoration! as BoxDecoration;
}

Color? _rowColor(WidgetTester tester, String letter) =>
    _rowDecoration(tester, letter).color;

BorderSide _rowTopRule(WidgetTester tester, String letter) {
  final border = _rowDecoration(tester, letter).border as Border?;
  return border?.top ?? BorderSide.none;
}

Future<void> _answer(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.text('Next question'));
  await tester.pumpAndSettle();
}

InMemoryLocalStore _store({QuizResultRecord? results}) {
  final store = InMemoryLocalStore(
    settings: const UserSettings(onboardingComplete: true),
  );
  if (results != null) store.writeQuizResults(results);
  return store;
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  required bool dark,
  InMemoryLocalStore? store,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/quiz/1',
    routes: [
      GoRoute(path: '/quiz/:id', builder: (_, _) => const QuizScreen()),
      GoRoute(
        path: '/completion/:id',
        builder: (_, _) => const CompletionScreen(),
      ),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...bundledContentOverrides,
        localStoreServiceProvider.overrideWithValue(store ?? _store()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        routerConfig: router,
        builder: disableAnimations
            ? (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              )
            : null,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
