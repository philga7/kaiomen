import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/features/onboarding/screens/welcome_onboarding_screen.dart';
import 'package:kindling/features/onboarding/widgets/privacy_notice.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/screens/privacy_screen.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';
import 'package:kindling/features/settings/widgets/privacy_settings_card.dart';

import '../../../support/in_memory_local_store.dart';

// The copy Phil approved, word for word. Kept as literals on purpose, so a
// change to AppStrings has to be made here too.
const _notice =
    'We count things like chapters finished to make Kaiomen better. No ads. ';
const _page = <(String, String)>[
  (
    "If you're a guest.",
    ' Your streak, XP, settings and reading history are saved only in this '
        'browser. Kaiomen makes an anonymous account for it, with no name or '
        'email.',
  ),
  (
    'If you sign in with Google.',
    ' We save your streak, XP, quiz scores, reading history and reading '
        'settings to your account, so they follow you to other devices. '
        'Google shares your name, email and profile picture with us, and they '
        'are kept with your account. We use them only to sign you in.',
  ),
  (
    'What we count.',
    ' We use Google Analytics to see how people use Kaiomen: the daily time '
        'you pick, whether you choose a rest day, the chapters and stories '
        'you finish, your quiz scores, when you sign in, and how long streaks '
        'last. It also gives us basic details such as your browser and rough '
        'location. It uses cookies.',
  ),
  (
    "What we don't do.",
    " We don't show ads, sell your data, or send your name to analytics.",
  ),
  (
    "Where it's kept.",
    " Accounts and saved progress are stored with Google's Firebase service.",
  ),
  (
    'Delete your account.',
    ' Go to Settings and choose "Delete my account". That removes your '
        'account and the progress saved in it. We keep only a random ID and '
        'the date, so nothing can be saved to it again.',
  ),
  (
    'Turn off counting.',
    ' Go to Settings and switch off "Share how you use Kaiomen".',
  ),
];
const _switchLabel = 'Share how you use Kaiomen';

class _FailingStore extends InMemoryLocalStore {
  @override
  Future<void> writeSettings(UserSettings value) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    throw StateError('write failed');
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  InMemoryLocalStore? store,
  bool dark = false,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        localStoreServiceProvider.overrideWithValue(
          store ?? InMemoryLocalStore(),
        ),
      ],
      child: MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _hosted(Widget child) => Scaffold(
  body: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: ListView(children: [child]),
  ),
);

Widget _noticeHost({VoidCallback? onTap}) =>
    _hosted(PrivacyNotice(onPrivacyTap: onTap ?? () {}));

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('privacy page', () {
    testWidgets('shows the approved copy with only the leads bold', (
      tester,
    ) async {
      await _pump(tester, const PrivacyScreen());

      expect(find.text('Your privacy'), findsOneWidget);
      final paragraphs = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(LedgerPanel),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.textSpan! as TextSpan)
          .toList();
      expect(paragraphs, hasLength(_page.length));
      for (final (i, (lead, body)) in _page.indexed) {
        final spans = paragraphs[i].children!.cast<TextSpan>();
        expect(spans.map((s) => s.text), [lead, body]);
        expect(spans.first.style!.fontWeight, FontWeight.w700);
        expect(spans.last.style?.fontWeight, isNull);
      }
    });

    testWidgets('links to its plain web page, in the web app only', (
      tester,
    ) async {
      final link = find.text('Open as a web page');
      await _pump(tester, const PrivacyScreen(isWeb: true));
      expect(link, findsOneWidget);
      await tester.ensureVisible(link);
      await tester.tap(link);
      expect(tester.takeException(), isNull);

      await _pump(tester, const PrivacyScreen());
      expect(link, findsNothing);
    });

    testWidgets('dark mode draws the panel on the dark surface', (
      tester,
    ) async {
      await _pump(tester, const PrivacyScreen(), dark: true);

      final frame = tester.widget<DecoratedBox>(
        find.byKey(LedgerPanel.frameKey),
      );
      expect((frame.decoration as BoxDecoration).color, AppColors.surfaceDark);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        AppColors.parchmentDark,
      );
    });
  });

  group('Welcome notice', () {
    testWidgets('shows the approved line, and only "Privacy" is the link', (
      tester,
    ) async {
      var taps = 0;
      final semantics = tester.ensureSemantics();
      await _pump(tester, _noticeHost(onTap: () => taps++));

      final text = tester.widget<Text>(
        find
            .descendant(
              of: find.byType(PrivacyNotice),
              matching: find.byType(Text),
            )
            .first,
      );
      final spans = (text.textSpan! as TextSpan).children!;
      expect((spans.first as TextSpan).text, _notice);
      expect(
        tester.widget<Text>(find.text('Privacy')).style!.fontWeight,
        FontWeight.w700,
      );

      expect(
        tester.getSemantics(find.text('Privacy')),
        isSemantics(
          label: 'Privacy',
          isLink: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      await tester.tapAt(
        tester.getTopLeft(find.byType(PrivacyNotice)) + const Offset(4, 20),
      );
      expect(taps, 0);
      await tester.tap(find.text('Privacy'));
      expect(taps, 1);
      semantics.dispose();
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('the link is at least 44px each way at ${scale}x text', (
        tester,
      ) async {
        await _pump(tester, _noticeHost(), textScale: scale);

        final rect = tester.getRect(find.byKey(PrivacyNotice.linkKey));
        expect(rect.height, greaterThanOrEqualTo(43.9));
        expect(rect.width, greaterThanOrEqualTo(43.9));
        // Seven test-font glyphs (14px + 0.25 tracking): scaled once, not twice.
        expect(rect.width, closeTo(99.75 * scale, 0.1));
      });
    }
  });

  group('Settings rows', () {
    testWidgets('sit at the end of Settings', (tester) async {
      await _pump(tester, const SettingsScreen(), size: const Size(1000, 2000));

      final card = tester.getRect(find.byType(PrivacySettingsCard));
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text(_switchLabel), findsOneWidget);
      expect(
        card.top,
        greaterThan(tester.getRect(find.text('The Discipline')).bottom),
      );
    });

    testWidgets('the switch is on by default, saves, and survives a relaunch', (
      tester,
    ) async {
      final store = InMemoryLocalStore();
      bool shown() => tester.widget<Switch>(find.byType(Switch)).value;

      await _pump(tester, _hosted(const PrivacySettingsCard()), store: store);
      expect(shown(), isTrue);

      await tester.tap(find.text(_switchLabel));
      await tester.pumpAndSettle();
      expect(shown(), isFalse);
      expect(store.settings.analyticsEnabled, isFalse);

      await _pump(tester, _hosted(const PrivacySettingsCard()), store: store);
      expect(shown(), isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(shown(), isTrue);
      expect(store.settings.analyticsEnabled, isTrue);
    });

    testWidgets('the switch goes back when the save fails', (tester) async {
      await _pump(
        tester,
        _hosted(const PrivacySettingsCard()),
        store: _FailingStore(),
      );
      bool shown() => tester.widget<Switch>(find.byType(Switch)).value;

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(shown(), isFalse);

      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isA<StateError>());
      expect(shown(), isTrue);
    });

    testWidgets('read out as one labeled link and one labeled switch', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, _hosted(const PrivacySettingsCard()));

      expect(
        tester.getSemantics(find.text('Privacy')),
        isSemantics(
          label: 'Privacy',
          isLink: true,
          isButton: false,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text(_switchLabel)),
        isSemantics(
          label: _switchLabel,
          hasToggledState: true,
          isToggled: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  testWidgets('Welcome keeps the notice and Continue on a small screen', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const WelcomeOnboardingScreen()),
      ],
    );
    addTearDown(router.dispose);
    await _pump(
      tester,
      Router.withConfig(config: router),
      size: const Size(320, 568),
      textScale: 2,
    );
    // The CONTINUE row is wider than 320px in the test font alone.
    final overflow = tester.takeException();
    if (overflow != null) expect('$overflow', contains('on the right'));

    final notice = tester.getRect(find.byType(PrivacyNotice));
    final button = tester.getRect(find.byType(FilledButton));
    expect(notice.top, greaterThanOrEqualTo(0));
    expect(notice.bottom, lessThanOrEqualTo(button.top));
    expect(button.bottom, lessThanOrEqualTo(568));

    // The way to sign in is below them, and can be reached.
    final signIn = find.text('I already have an account');
    await tester.ensureVisible(signIn);
    await tester.pumpAndSettle();
    expect(tester.getRect(signIn).bottom, lessThanOrEqualTo(568));
  });

  for (final dark in [false, true]) {
    final surfaces = <String, Widget>{
      'the privacy page': const PrivacyScreen(isWeb: true),
      'the Welcome notice': _noticeHost(),
      'the Settings rows': _hosted(const PrivacySettingsCard()),
    };
    for (final MapEntry(key: name, value: widget) in surfaces.entries) {
      testWidgets(
        '$name fits 320px with 2x text (${dark ? 'dark' : 'light'})',
        (tester) async {
          await _pump(
            tester,
            widget,
            dark: dark,
            size: const Size(320, 568),
            textScale: 2,
          );
          expect(tester.takeException(), isNull);

          final scrollable = find.byType(Scrollable).first;
          await tester.drag(scrollable, const Offset(0, -4000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
