import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/in_memory_local_store.dart';

const _bonus = '+25 bonus for perfect score';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Next Question advances to question 2, not completion', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router);

    expect(find.text('Question 1 of 2'), findsOneWidget);
    await tester.tap(find.text('A dove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Question'));
    await tester.pumpAndSettle();

    expect(find.text('Question 2 of 2'), findsOneWidget);
    expect(find.text('Story Complete!'), findsNothing);
    // Question 2 starts unanswered.
    expect(find.text('Next Question'), findsNothing);
  });

  testWidgets('answering both correctly completes with the perfect bonus', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router);

    await _answerAndNext(tester, 'A dove');
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(find.text(_bonus), findsOneWidget);
  });

  testWidgets('a wrong answer completes without the perfect bonus', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    await _pump(tester, router);

    await _answerAndNext(tester, 'Fire'); // wrong on question 1
    await _answerCorrectlyAndFinish(tester);

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(find.text(_bonus), findsNothing);
  });
}

Future<void> _answerAndNext(WidgetTester tester, String answer) async {
  await tester.tap(find.text(answer));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Next Question'));
  await tester.pumpAndSettle();
}

/// Question 2's correct option is "B" (see the sample questions).
Future<void> _answerCorrectlyAndFinish(WidgetTester tester) async {
  await tester.tap(find.text('B').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Next Question'));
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

Future<void> _pump(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStoreServiceProvider.overrideWithValue(
          InMemoryLocalStore(
            settings: const UserSettings(onboardingComplete: true),
          ),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}
