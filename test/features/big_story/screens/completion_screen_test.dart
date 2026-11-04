import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/in_memory_local_store.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'completion goes home and does not offer Story 2 or a 47-day streak',
    (tester) async {
      final router = _router();
      addTearDown(router.dispose);

      await _pump(tester, router);

      expect(find.textContaining('47'), findsNothing);
      expect(find.textContaining('Story 2'), findsNothing);
      expect(find.text('Continue to Story 2'), findsNothing);
      expect(find.textContaining('The Arrival'), findsOneWidget);
      expect(find.text('+50 XP'), findsOneWidget);
      expect(find.text('+25 bonus for perfect score'), findsOneWidget);
      expect(find.text('Return Home'), findsOneWidget);

      await tester.tap(find.text('Return Home'));
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
      expect(find.textContaining('opened /story/'), findsNothing);
    },
  );

  testWidgets('a fresh guest sees a streak of 0 days', (tester) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(tester, router);

    expect(find.text('0 days'), findsOneWidget);
    expect(find.textContaining('47'), findsNothing);
    expect(find.textContaining('-day streak'), findsNothing);
  });

  testWidgets('a saved streak of 3 days is the streak on screen', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(tester, router, stats: const UserStats(streakCount: 3));

    expect(find.text('3 days'), findsOneWidget);
    expect(find.text('0 days'), findsNothing);
    expect(find.textContaining('47'), findsNothing);
  });
}

GoRouter _router() {
  return GoRouter(
    initialLocation: '/completion/1?perfect=1',
    routes: [
      GoRoute(
        path: '/completion/:id',
        builder: (_, _) => const CompletionScreen(),
      ),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
      GoRoute(
        path: '/story/:id',
        builder: (_, state) => Text('opened ${state.uri.path}'),
      ),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  GoRouter router, {
  UserStats stats = const UserStats(),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStoreServiceProvider.overrideWithValue(
          InMemoryLocalStore(
            settings: const UserSettings(onboardingComplete: true),
            stats: stats,
          ),
        ),
        streakClockProvider.overrideWithValue(() => DateTime(2026, 11, 4)),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}
