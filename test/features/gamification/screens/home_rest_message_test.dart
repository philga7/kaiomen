import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/rest_message_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/deferred_settings_store.dart';
import '../../../support/in_memory_local_store.dart';

const _message =
    'Rest is part of the practice. The story will be here tomorrow.';

/// Sunday, Dec 20 2026, mid-morning.
final _sunday = DateTime(2026, 12, 20, 9, 30);
final _nextSunday = DateTime(2026, 12, 27, 9, 30);

const _sundaySettings = UserSettings(
  onboardingComplete: true,
  sabbathDay: SabbathDay.sunday,
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late DateTime now;
  late ProviderContainer container;

  setUp(() => now = _sunday);

  /// Pumps Home in a new container, as a relaunch does.
  Future<void> pumpHome(
    WidgetTester tester,
    LocalStoreService store, {
    ThemeData? theme,
    Size size = const Size(390, 1400),
    double textScale = 1,
    bool guest = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        isGuestUserProvider.overrideWithValue(guest),
        showHomeGuestNudgeProvider.overrideWithValue(guest),
        streakClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder card() => find.ancestor(
    of: find.text(_message),
    matching: find.byType(LedgerPanel),
  );

  Finder close() =>
      find.descendant(of: card(), matching: find.byTooltip('Close'));

  Future<void> dismiss(WidgetTester tester) async {
    await tester.tap(close());
    await tester.pumpAndSettle();
  }

  testWidgets('shows on the rest day, under the status line and above the '
      'guest nudge', (tester) async {
    await pumpHome(
      tester,
      InMemoryLocalStore(settings: _sundaySettings),
      guest: true,
    );

    expect(card(), findsOneWidget);
    final top = tester.getTopLeft(card()).dy;
    expect(
      top,
      greaterThan(tester.getBottomLeft(find.textContaining('SUN DEC 20')).dy),
    );
    expect(
      tester.getBottomLeft(card()).dy,
      lessThan(tester.getTopLeft(find.text('Keep your progress')).dy),
    );
  });

  testWidgets('does not show on another day', (tester) async {
    now = DateTime(2026, 12, 21, 9, 30);
    await pumpHome(tester, InMemoryLocalStore(settings: _sundaySettings));
    expect(find.text(_message), findsNothing);
  });

  testWidgets('does not show when no rest day is set', (tester) async {
    final store = InMemoryLocalStore(
      settings: const UserSettings(onboardingComplete: true, sabbathDay: null),
    );
    for (var day = 0; day < 7; day++) {
      now = DateTime(2026, 12, 20 + day, 9, 30);
      await pumpHome(tester, store);
      expect(find.text(_message), findsNothing, reason: '$now');
    }
  });

  testWidgets('dismissing hides it for the day, also after a relaunch, and it '
      'shows again next week', (tester) async {
    final store = InMemoryLocalStore(settings: _sundaySettings);
    await pumpHome(tester, store);

    await dismiss(tester);
    expect(find.text(_message), findsNothing);
    expect(store.settings.toMap()['rest_message_dismissed_on'], '2026-12-20');

    now = DateTime(2026, 12, 20, 23, 59);
    await pumpHome(tester, store);
    expect(find.text(_message), findsNothing);

    now = _nextSunday;
    await pumpHome(tester, store);
    expect(find.text(_message), findsOneWidget);
  });

  testWidgets('a rest day changed in Settings shows and hides it at once', (
    tester,
  ) async {
    now = DateTime(2026, 12, 18, 9, 30); // Friday
    await pumpHome(tester, InMemoryLocalStore(settings: _sundaySettings));
    expect(find.text(_message), findsNothing);
    final settings = container.read(settingsProvider.notifier);

    settings.setSabbathDay(SabbathDay.friday);
    await tester.pumpAndSettle();
    expect(find.text(_message), findsOneWidget);

    settings.setSabbathDay(null);
    await tester.pumpAndSettle();
    expect(find.text(_message), findsNothing);
  });

  testWidgets('a rest day change after a dismissal keeps both', (tester) async {
    final store = InMemoryLocalStore(settings: _sundaySettings);
    await pumpHome(tester, store);
    await dismiss(tester);

    final settings = container.read(settingsProvider.notifier);
    settings.setSabbathDay(SabbathDay.monday);
    settings.setSabbathDay(SabbathDay.sunday);
    await tester.pumpAndSettle();

    expect(find.text(_message), findsNothing);
    expect(store.settings.toMap()['rest_message_dismissed_on'], '2026-12-20');
  });

  test('a dismissal between two slow setting saves loses nothing', () async {
    final store = DeferredSettingsStore(settings: _sundaySettings);
    final container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        streakClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    final settings = container.read(settingsProvider.notifier);
    settings.setSabbathDay(SabbathDay.monday);
    unawaited(container.read(restMessageProvider.notifier).dismiss());
    settings.setThemeMode(ThemeMode.dark);
    await store.flush();

    expect(store.settings.sabbathDay, SabbathDay.monday);
    expect(store.settings.restMessageDismissedOn, '2026-12-20');
    expect(store.settings.theme, ThemePreference.dark);
  });

  testWidgets('comes and goes at midnight while Home stays open', (
    tester,
  ) async {
    now = DateTime(2026, 12, 19, 23, 59, 50);
    await pumpHome(tester, InMemoryLocalStore(settings: _sundaySettings));
    expect(find.text(_message), findsNothing);

    now = DateTime(2026, 12, 20, 0, 0, 1);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text(_message), findsOneWidget);
    expect(find.textContaining('SUN DEC 20'), findsOneWidget);

    now = DateTime(2026, 12, 21, 0, 0, 1);
    await tester.pump(const Duration(days: 1));
    await tester.pumpAndSettle();
    expect(find.text(_message), findsNothing);
  });

  testWidgets('is right on return when midnight passed behind another screen', (
    tester,
  ) async {
    now = DateTime(2026, 12, 19, 23, 59, 50);
    await pumpHome(tester, InMemoryLocalStore(settings: _sundaySettings));

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('up'))),
    );
    await tester.pumpAndSettle();
    now = DateTime(2026, 12, 20, 0, 5);
    await tester.pump(const Duration(minutes: 5));
    navigator.pop();
    await tester.pumpAndSettle();

    expect(find.text(_message), findsOneWidget);
    expect(find.textContaining('SUN DEC 20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a dismissal that cannot be saved still hides it this session', (
    tester,
  ) async {
    final reported = <FlutterErrorDetails>[];
    final original = FlutterError.onError;
    final store = _FailingWriteStore(_sundaySettings);
    await pumpHome(tester, store);
    expect(close(), findsOneWidget);

    FlutterError.onError = reported.add;
    try {
      await dismiss(tester);
    } finally {
      FlutterError.onError = original;
    }

    expect(find.text(_message), findsNothing);
    expect(reported, hasLength(1));

    // Nothing was saved, so a relaunch shows it again.
    await pumpHome(tester, store);
    expect(find.text(_message), findsOneWidget);
  });

  testWidgets('reading on the rest day is not blocked and still counts', (
    tester,
  ) async {
    final store = InMemoryLocalStore(
      settings: _sundaySettings,
      stats: const UserStats(
        streakCount: 4,
        longestStreak: 9,
        lastReadDate: '2026-12-19',
      ),
    );
    await pumpHome(tester, store);

    expect(find.text('Start').hitTestable(), findsOneWidget);
    expect(find.text('Read').hitTestable(), findsOneWidget);

    await container.read(streakProvider.notifier).recordReading();
    await tester.pumpAndSettle();
    expect(store.stats.streakCount, 5);
    expect(store.stats.lastReadDate, '2026-12-20');
    expect(find.text(_message), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('is a flat panel in ${dark ? 'dark' : 'light'} mode', (
      tester,
    ) async {
      await pumpHome(
        tester,
        InMemoryLocalStore(settings: _sundaySettings),
        theme: dark ? AppTheme.dark : AppTheme.light,
      );

      final frame = tester.widget<DecoratedBox>(
        find.descendant(of: card(), matching: find.byKey(LedgerPanel.frameKey)),
      );
      final decoration = frame.decoration as BoxDecoration;
      expect(
        decoration.color,
        dark ? AppColors.surfaceDark : AppColors.surfaceLight,
      );
      expect(decoration.boxShadow, isNull);
      expect(
        tester.widget<Text>(find.text(_message)).style?.color,
        KindlingColors.of(tester.element(card())).textPrimary,
      );
    });

    testWidgets('fits 320px at 2x text (${dark ? 'dark' : 'light'})', (
      tester,
    ) async {
      await pumpHome(
        tester,
        InMemoryLocalStore(settings: _sundaySettings),
        theme: dark ? AppTheme.dark : AppTheme.light,
        size: const Size(320, 1400),
        textScale: 2,
      );
      final panel = tester.getRect(card());
      expect(panel.left, greaterThanOrEqualTo(0));
      expect(panel.right, lessThanOrEqualTo(320));
      expect(tester.getRect(find.text(_message)).right, lessThan(panel.right));
      expect(tester.takeException(), isNull);
      await dismiss(tester);
      expect(find.text(_message), findsNothing);
    });
  }

  testWidgets('the close button is a 44px target, also in desktop browsers', (
    tester,
  ) async {
    await pumpHome(
      tester,
      InMemoryLocalStore(settings: _sundaySettings),
      theme: AppTheme.light.copyWith(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
    final size = tester.getSize(
      find.descendant(of: card(), matching: find.byType(IconButton)),
    );
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('the message is its own semantics node', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester, InMemoryLocalStore(settings: _sundaySettings));
    expect(find.bySemanticsLabel(_message), findsOneWidget);
    semantics.dispose();
  });
}

class _FailingWriteStore extends InMemoryLocalStore {
  _FailingWriteStore(UserSettings settings) : super(settings: settings);

  @override
  Future<void> writeSettings(UserSettings value) async =>
      throw StateError('write failed');
}
