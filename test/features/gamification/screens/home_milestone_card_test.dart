import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/in_memory_local_store.dart';

const _copy = {
  7: ('7 days.', 'A full week of reading.'),
  30: ('30 days.', 'A month in the story.'),
  100: ('100 days.', 'One hundred days of reading.'),
  365: ('365 days.', 'A whole year.'),
};

/// Wednesday; the default Sabbath is Sunday.
final _wednesday = DateTime(2026, 11, 18, 12);

class _Bible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 1;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: 'mark',
      name: 'Mark',
      testament: 'new',
      chapterCount: 16,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async =>
      BibleChapter(
        bookSlug: bookSlug,
        bookName: 'Mark',
        number: chapter,
        verses: const [
          BibleVerse(number: 1, text: 'They came to the other side.'),
        ],
      );
}

InMemoryLocalStore _storeAt(
  int streak, {
  SabbathDay sabbathDay = SabbathDay.sunday,
}) => InMemoryLocalStore(
  settings: UserSettings(onboardingComplete: true, sabbathDay: sabbathDay),
  stats: UserStats(
    streakCount: streak,
    longestStreak: streak,
    lastReadDate: '2026-11-17',
  ),
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late ProviderContainer container;
  late GoRouter router;

  /// Pumps the app with its real router in a new container, as a launch does.
  Future<void> launch(
    WidgetTester tester,
    InMemoryLocalStore store, {
    String at = '/home',
    ThemeData? theme,
    Size size = const Size(390, 1400),
    double textScale = 1,
    DateTime? now,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    container = ProviderContainer(
      overrides: [
        bibleContentServiceProvider.overrideWithValue(_Bible()),
        localStoreServiceProvider.overrideWithValue(store),
        streakClockProvider.overrideWithValue(() => now ?? _wednesday),
      ],
    );
    addTearDown(container.dispose);
    router = container.read(routerProvider);
    if (at != '/home') router.go(at);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> read(WidgetTester tester) async {
    await container.read(streakProvider.notifier).recordReading();
    await tester.pumpAndSettle();
  }

  Finder card(int days) => find.ancestor(
    of: find.text(_copy[days]!.$1),
    matching: find.byType(LedgerPanel),
  );

  Future<void> close(WidgetTester tester, int days) async {
    await tester.tap(
      find.descendant(of: card(days), matching: find.byTooltip('Close')),
    );
    await tester.pumpAndSettle();
  }

  Future<void> goTo(WidgetTester tester, String location) async {
    router.go(location);
    await tester.pumpAndSettle();
  }

  void expectNoCard() {
    for (final (title, line) in _copy.values) {
      expect(find.text(title), findsNothing);
      expect(find.text(line), findsNothing);
    }
  }

  for (final MapEntry(key: days, value: (title, line)) in _copy.entries) {
    testWidgets('the read that reaches $days shows its words once', (
      tester,
    ) async {
      final store = _storeAt(days - 1);
      await launch(tester, store);
      expectNoCard();

      await read(tester);

      expect(find.text(title), findsOneWidget);
      expect(find.text(line), findsOneWidget);
    });
  }

  testWidgets('sits under the status line and above the rest message', (
    tester,
  ) async {
    await launch(tester, _storeAt(6, sabbathDay: SabbathDay.wednesday));
    await read(tester);

    expect(
      tester.getTopLeft(card(7)).dy,
      greaterThan(tester.getBottomLeft(find.textContaining('WED NOV 18')).dy),
    );
    expect(
      tester.getBottomLeft(card(7)).dy,
      lessThan(tester.getTopLeft(find.textContaining('Rest is part')).dy),
    );
  });

  testWidgets('closing removes it, and a rebuild, a tab change and a '
      'relaunch do not bring it back', (tester) async {
    final store = _storeAt(6);
    await launch(tester, store);
    await read(tester);

    await close(tester, 7);
    expectNoCard();

    container.invalidate(streakProvider);
    await tester.pumpAndSettle();
    expectNoCard();

    await goTo(tester, '/profile');
    await goTo(tester, '/home');
    expectNoCard();

    await launch(tester, store);
    expectNoCard();
  });

  testWidgets('an open card stays through a rebuild and a tab change', (
    tester,
  ) async {
    await launch(tester, _storeAt(6));
    await read(tester);

    container.invalidate(streakProvider);
    await tester.pumpAndSettle();
    await goTo(tester, '/profile');
    await goTo(tester, '/home');

    expect(card(7), findsOneWidget);
  });

  testWidgets('a next-day read on another tab has cleared it on return', (
    tester,
  ) async {
    await launch(tester, _storeAt(6));
    await read(tester);
    await goTo(tester, '/profile');

    await container
        .read(streakProvider.notifier)
        .recordReading(now: DateTime(2026, 11, 19, 12));
    await tester.pumpAndSettle();
    await goTo(tester, '/home');

    expectNoCard();
  });

  Future<void> markAsRead(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Mark as Read'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Mark as Read'));
    await tester.pumpAndSettle();
  }

  testWidgets('finishing a chapter at streak 6, with Home never opened, lands '
      'on Home with the card', (tester) async {
    final store = _storeAt(6);
    await launch(tester, store, at: '/chapter/mark/5');
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);

    await markAsRead(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('7 days.'), findsOneWidget);
    expect(find.text('A full week of reading.'), findsOneWidget);
    expect(store.stats.streakCount, 7);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finishing a chapter after Home was opened lands on Home with '
      'the card', (tester) async {
    await launch(tester, _storeAt(6));
    await goTo(tester, '/chapter/mark/5');

    await markAsRead(tester);

    expect(find.text('7 days.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeping the streak with Grace Reset shows the card', (
    tester,
  ) async {
    // Read on Tuesday; it is now Thursday.
    await launch(
      tester,
      _storeAt(6),
      at: '/chapter/mark/5',
      now: DateTime(2026, 11, 19, 12),
    );
    await markAsRead(tester);
    await tester.tap(find.text('Keep my streak'));
    await tester.pumpAndSettle();

    expect(find.text('7 days.'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    ThemeData theme() => dark ? AppTheme.dark : AppTheme.light;

    testWidgets('uses the theme colors in $mode mode', (tester) async {
      await launch(tester, _storeAt(6), theme: theme());
      await read(tester);

      final colors = KindlingColors.of(tester.element(card(7)));
      expect(
        tester.widget<Text>(find.text('7 days.')).style?.color,
        colors.amberInk,
      );
      expect(
        tester.widget<Text>(find.text('A full week of reading.')).style?.color,
        colors.textPrimary,
      );
    });

    for (final days in _copy.keys) {
      testWidgets('$days fits 320px at 2x text ($mode)', (tester) async {
        await launch(
          tester,
          _storeAt(days - 1),
          theme: theme(),
          size: const Size(320, 1400),
          textScale: 2,
        );
        await read(tester);

        final panel = tester.getRect(card(days));
        expect(panel.left, greaterThanOrEqualTo(0));
        expect(panel.right, lessThanOrEqualTo(320));
        expect(tester.takeException(), isNull);
        await close(tester, days);
        expectNoCard();
      });
    }
  }

  testWidgets('the close button is a 44px target, also in desktop browsers', (
    tester,
  ) async {
    await launch(
      tester,
      _storeAt(6),
      theme: AppTheme.light.copyWith(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
    await read(tester);

    final size = tester.getSize(
      find.descendant(of: card(7), matching: find.byType(IconButton)),
    );
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('the words are their own semantics node', (tester) async {
    final semantics = tester.ensureSemantics();
    await launch(tester, _storeAt(6));
    await read(tester);

    expect(
      find.bySemanticsLabel('7 days.\nA full week of reading.'),
      findsOneWidget,
    );
    // Without a node of its own the label moves up to the Close button's parent.
    expect(tester.getSemantics(find.text('7 days.')).childrenCount, 0);
    semantics.dispose();
  });
}
