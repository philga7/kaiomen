import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

const _bonus = '+25 bonus for perfect score';

class _FailQuizWrite extends InMemoryLocalStore {
  _FailQuizWrite()
    : super(settings: const UserSettings(onboardingComplete: true));

  var failQuizWrite = true;

  @override
  Future<void> writeQuizResults(QuizResultRecord results) {
    if (failQuizWrite) return Future.error(StateError('disk full'));
    return super.writeQuizResults(results);
  }
}

class _FailProgressWrite extends InMemoryLocalStore {
  _FailProgressWrite()
    : super(settings: const UserSettings(onboardingComplete: true));

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) =>
      Future.error(StateError('disk full'));
}

/// Holds the quiz result save until [release] completes.
class _SlowQuizWrite extends InMemoryLocalStore {
  _SlowQuizWrite()
    : super(settings: const UserSettings(onboardingComplete: true));

  final release = Completer<void>();
  var progressWrites = 0;

  @override
  Future<void> writeQuizResults(QuizResultRecord results) async {
    await release.future;
    await super.writeQuizResults(results);
  }

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) {
    progressWrites++;
    return super.writeBigStoryProgress(progress);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('pressing an answer card scales it to 0.97 and back (KIN-42)', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router, _store());

    AnimatedScale scaleOf(String text) => tester.widget<AnimatedScale>(
      find.ancestor(of: find.text(text), matching: find.byType(AnimatedScale)),
    );

    expect(scaleOf('The Spirit, like a dove').scale, 1.0);
    expect(
      scaleOf('The Spirit, like a dove').duration,
      const Duration(milliseconds: 150),
    );
    expect(scaleOf('The Spirit, like a dove').curve, Curves.easeOut);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('The Spirit, like a dove')),
    );
    // The quiz list scrolls, so tap-down lands after the press timeout.
    await tester.pump(kPressTimeout);
    expect(scaleOf('The Spirit, like a dove').scale, 0.97);
    expect(scaleOf('Fire').scale, 1.0);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(scaleOf('The Spirit, like a dove').scale, 1.0);
    expect(find.text('Next question'), findsOneWidget);
  });

  testWidgets('a quick tap still dips the card before it settles (KIN-42)', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router, _store());

    AnimatedScale scaleOf(String text) => tester.widget<AnimatedScale>(
      find.ancestor(of: find.text(text), matching: find.byType(AnimatedScale)),
    );

    await tester.tap(find.text('The Spirit, like a dove'));
    await tester.pump();
    expect(scaleOf('The Spirit, like a dove').scale, 0.97);

    await tester.pumpAndSettle();
    expect(scaleOf('The Spirit, like a dove').scale, 1.0);
  });

  testWidgets('answer card border animates over 150ms easeOut (KIN-42)', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router, _store());

    final card = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.text('The Spirit, like a dove'),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(card.duration, const Duration(milliseconds: 150));
    expect(card.curve, Curves.easeOut);
  });

  testWidgets('answered cards no longer scale on press (KIN-42)', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router, _store());

    await tester.tap(find.text('The Spirit, like a dove'));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Fire')),
    );
    await tester.pump(kPressTimeout);
    final scale = tester.widget<AnimatedScale>(
      find.ancestor(
        of: find.text('Fire'),
        matching: find.byType(AnimatedScale),
      ),
    );
    expect(scale.scale, 1.0);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('Next question advances to question 2, not completion', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router, _store());

    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.text('The Spirit, like a dove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();

    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Story Complete!'), findsNothing);
    // Question 2 starts unanswered.
    expect(find.text('Next question'), findsNothing);
  });

  testWidgets('answering both correctly completes with the perfect bonus', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _store();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'The Spirit, like a dove');
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text(_bonus), findsOneWidget);
    expect(router.state.uri.queryParameters.containsKey('perfect'), isFalse);
    expect(store.readStats().totalXp, 75);
    expect(store.readQuizResults()['1']?.correctCount, 2);
    expect(store.readQuizResults()['1']?.xpAwarded, 75);
  });

  testWidgets('a wrong answer completes without the perfect bonus', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _store();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'Fire'); // wrong on question 1
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text(_bonus), findsNothing);
    expect(router.state.uri.queryParameters.containsKey('perfect'), isFalse);
    expect(store.readStats().totalXp, 50);
    expect(store.readQuizResults()['1']?.correctCount, 1);
    expect(store.readQuizResults()['1']?.xpAwarded, 50);
  });

  testWidgets('a failed save stays on the question and a retry can finish', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _FailQuizWrite();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'The Spirit, like a dove');
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text(AppStrings.quizSaveError), findsOneWidget);
    expect(find.text('Story Complete!'), findsNothing);
    expect(store.readStats().totalXp, 0);

    store.failQuizWrite = false;
    await tester.tap(find.text('Finish quiz'));
    await tester.pumpAndSettle();

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(store.readStats().totalXp, 75);
  });

  testWidgets('a failed progress save still pays and completes (KIN-127)', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _FailProgressWrite();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'The Spirit, like a dove');
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(store.readQuizResults()['1']?.correctCount, 2);
    expect(store.readStats().totalXp, 75);
    expect(store.readBigStoryProgress().completedStories, isEmpty);
  });

  testWidgets('a double tap on Finish quiz, then leaving mid-save, still saves '
      'the story once (KIN-127)', (tester) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _SlowQuizWrite();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'The Spirit, like a dove');
    await tester.tap(find.text('C').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish quiz'));
    await tester.tap(find.text('Finish quiz'));
    await tester.pump();

    router.go('/home');
    await tester.pumpAndSettle();
    store.release.complete();
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/home');
    expect(store.readBigStoryProgress().completedStories, [0]);
    expect(store.progressWrites, 1);
    expect(store.readStats().totalXp, 75);
  });

  testWidgets('a better retake pays only the perfect-score difference', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _store();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'Fire');
    await _answerCorrectlyAndFinish(tester);
    expect(store.readStats().totalXp, 50);

    router.go('/quiz/1');
    await tester.pumpAndSettle();
    await _answerAndNext(tester, 'The Spirit, like a dove');
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('+25 XP'), findsOneWidget);
    expect(find.text(_bonus), findsNothing);
    expect(store.readStats().totalXp, 75);
    expect(store.readQuizResults()['1']?.correctCount, 2);
    expect(store.readQuizResults()['1']?.xpAwarded, 75);
  });

  testWidgets('a worse retake keeps the best score and pays nothing more', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = _store();
    await _pump(tester, router, store);

    await _answerAndNext(tester, 'The Spirit, like a dove');
    await _answerCorrectlyAndFinish(tester);
    expect(store.readStats().totalXp, 75);

    router.go('/quiz/1');
    await tester.pumpAndSettle();
    await _answerAndNext(tester, 'Fire');
    await _answerCorrectlyAndFinish(tester);

    expect(find.text(_bonus), findsNothing);
    expect(
      find.text("Already earned. This retake didn't add XP."),
      findsOneWidget,
    );
    expect(store.readStats().totalXp, 75);
    expect(store.readQuizResults()['1']?.correctCount, 2);
  });
}

Future<void> _answerAndNext(WidgetTester tester, String answer) async {
  await tester.tap(find.text(answer));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Next question'));
  await tester.pumpAndSettle();
}

/// Question 2's correct option is "C" (see 001.json).
Future<void> _answerCorrectlyAndFinish(WidgetTester tester) async {
  await tester.tap(find.text('C').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Finish quiz'));
  await tester.pumpAndSettle();
}

GoRouter _router() {
  return GoRouter(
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
}

InMemoryLocalStore _store() {
  return InMemoryLocalStore(
    settings: const UserSettings(onboardingComplete: true),
  );
}

Future<void> _pump(
  WidgetTester tester,
  GoRouter router,
  InMemoryLocalStore store,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...bundledContentOverrides,
        localStoreServiceProvider.overrideWithValue(store),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}
