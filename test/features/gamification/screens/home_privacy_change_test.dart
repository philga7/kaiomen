import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/screens/privacy_screen.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

/// Phil's words (KIN-196).
const _line =
    'Our privacy page has changed: you can now sign in to save your progress.';

/// Settings as a browser that last ran an older version saved them.
UserSettings _saved(Map<String, dynamic> extra) => UserSettings.fromMap({
  'onboarding_complete': true,
  'privacy_notice_seen': true,
  ...extra,
});

class _FullStore extends InMemoryLocalStore {
  _FullStore({super.settings});

  @override
  Future<void> writeSettings(UserSettings value) async =>
      throw StateError('disk full');
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> launch(
    WidgetTester tester,
    InMemoryLocalStore store, {
    bool? signInEnabled,
    ThemeData? theme,
    Size size = const Size(390, 1800),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        if (signInEnabled != null)
          signInEnabledProvider.overrideWithValue(signInEnabled),
        ...bundledContentOverrides,
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: container.read(routerProvider),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inCard(Finder finder) => find.descendant(
    of: find.ancestor(of: find.text(_line), matching: find.byType(LedgerPanel)),
    matching: finder,
  );

  testWidgets('a reader who saw the old page is told, until they close it', (
    tester,
  ) async {
    final store = InMemoryLocalStore(settings: _saved({}));
    await launch(tester, store);
    expect(find.text(_line), findsOneWidget);

    await tester.tap(inCard(find.byTooltip('Close')));
    await tester.pumpAndSettle();
    expect(find.text(_line), findsNothing);

    await launch(tester, store);
    expect(find.text(_line), findsNothing);
  });

  testWidgets('the link opens the privacy page, and that is enough', (
    tester,
  ) async {
    final store = InMemoryLocalStore(settings: _saved({}));
    await launch(tester, store);

    await tester.tap(inCard(find.text('Privacy')));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(_line), findsNothing);
    await launch(tester, store);
    expect(find.text(_line), findsNothing);
  });

  testWidgets('a reader who starts now never sees it', (tester) async {
    final store = InMemoryLocalStore();
    await launch(tester, store);

    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(store.settings.privacyNoticeSeen, isTrue);
    expect(find.text(_line), findsNothing);
    await launch(tester, store);
    expect(find.text(_line), findsNothing);
  });

  testWidgets('a reader who saw the old page but had not finished starting '
      'is told', (tester) async {
    final store = InMemoryLocalStore(
      settings: _saved({'onboarding_complete': false}),
    );
    await launch(tester, store);

    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text(_line), findsOneWidget);
  });

  for (final (name, extra, shows) in [
    ('never saw the page', {'privacy_notice_seen': false}, false),
    ('was told already', {'privacy_change_seen': true}, false),
    ('has a damaged value saved', {'privacy_change_seen': 'yes'}, true),
  ]) {
    testWidgets('a reader who $name ${shows ? 'is' : 'isn\'t'} told', (
      tester,
    ) async {
      await launch(tester, InMemoryLocalStore(settings: _saved(extra)));

      expect(find.text(_line), shows ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('nobody is told while sign-in is off', (tester) async {
    await launch(
      tester,
      InMemoryLocalStore(settings: _saved({})),
      signInEnabled: false,
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(_line), findsNothing);
  });

  testWidgets('it closes even when that can\'t be saved', (tester) async {
    await launch(tester, _FullStore(settings: _saved({})));

    await tester.tap(inCard(find.byTooltip('Close')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isA<StateError>());
    expect(find.text(_line), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('fits 320px at 2x text, dark: $dark', (tester) async {
      await launch(
        tester,
        InMemoryLocalStore(settings: _saved({})),
        theme: dark ? AppTheme.dark : AppTheme.light,
        size: const Size(320, 1800),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      final link = tester.getSize(
        find
            .ancestor(
              of: inCard(find.text('Privacy')),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(link.height, greaterThanOrEqualTo(44));
      expect(link.width, greaterThanOrEqualTo(44));
    });
  }
}
