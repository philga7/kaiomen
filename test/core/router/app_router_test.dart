import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/gamification/screens/profile_screen.dart';
import 'package:kindling/features/onboarding/screens/commitment_onboarding_screen.dart';
import 'package:kindling/features/onboarding/screens/sabbath_onboarding_screen.dart';
import 'package:kindling/features/onboarding/screens/welcome_onboarding_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/screens/privacy_screen.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';
import 'package:kindling/shared/widgets/app_shell.dart';

import '../../support/file_asset_bundle.dart';
import '../../support/in_memory_local_store.dart';

const _narrow = Size(390, 844);
const _wide = Size(1440, 900);

final _mark5 = BibleChapter(
  bookSlug: 'mark',
  bookName: 'Mark',
  number: 5,
  verses: const [
    BibleVerse(number: 1, text: 'They came to the other side of the sea.'),
  ],
);

final _mark6 = BibleChapter(
  bookSlug: 'mark',
  bookName: 'Mark',
  number: 6,
  verses: const [BibleVerse(number: 1, text: 'He went away from there.')],
);

class _FakeBibleContentService implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 3;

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
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    if (bookSlug == 'mark' && chapter == 5) return _mark5;
    if (bookSlug == 'mark' && chapter == 6) return _mark6;
    // The story reader's chapter.
    if (bookSlug == 'mark' && chapter == 1) {
      return const BibleChapter(
        bookSlug: 'mark',
        bookName: 'Mark',
        number: 1,
        verses: [
          BibleVerse(number: 1, text: 'The beginning of the Good News.'),
        ],
      );
    }
    throw BibleContentNotFoundException(bookSlug, chapter);
  }
}

InMemoryLocalStore _onboardedStore({
  bool onboarded = true,
  String currentBook = 'Mark',
  int currentChapter = 5,
}) => InMemoryLocalStore(
  settings: UserSettings(onboardingComplete: onboarded),
  currentBook: currentBook,
  currentChapter: currentChapter,
);

late ProviderContainer _container;

GoRouter get _router => _container.read(routerProvider);

String get _location =>
    _router.routerDelegate.currentConfiguration.last.matchedLocation;

Future<void> _pumpApp(
  WidgetTester tester, {
  String location = '/home',
  Size size = _narrow,
  InMemoryLocalStore? store,
  bool signInEnabled = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // Home's dense rows overflow at 390px only under the default test font
  // (Ahem), which is far wider than the app's real fonts; they do not overflow
  // in the real app. Layout is not under test, so swallow overflow errors.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('overflowed')) return;
    originalOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = originalOnError);

  tester.platformDispatcher.defaultRouteNameTestValue = location;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

  // A fresh container and router over the same store is what a browser
  // refresh does; the key forces the previous tree to unmount.
  _container = ProviderContainer(
    overrides: [
      bundledStoryOverride,
      signInEnabledProvider.overrideWithValue(signInEnabled),
      bibleContentServiceProvider.overrideWithValue(_FakeBibleContentService()),
      localStoreServiceProvider.overrideWithValue(store ?? _onboardedStore()),
    ],
  );
  addTearDown(_container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      key: UniqueKey(),
      container: _container,
      child: MaterialApp.router(routerConfig: _container.read(routerProvider)),
    ),
  );
  await tester.pumpAndSettle();
}

int _selectedIndex(WidgetTester tester) =>
    tester.widget<AppShell>(find.byType(AppShell)).currentIndex;

Finder _navDestination(IconData icon) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is NavigationBar || w.key == AppShell.railKey,
  ),
  matching: find.byIcon(icon),
);

Finder _scaffoldsWithBottomNav() => find.byWidgetPredicate(
  (w) => w is Scaffold && w.bottomNavigationBar != null,
);

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// Pushed routes do not update the router's own location until
// optionURLReflectsImperativeAPIs is set, so read it from the visible screen.
String _locationOf(WidgetTester tester, Type screen) =>
    GoRouterState.of(tester.element(find.byType(screen))).uri.toString();

Future<void> _finishOnboarding(WidgetTester tester) async {
  await _tapText(tester, 'CONTINUE');
  await _tapText(tester, 'Continue');
  await _tapText(tester, 'Get Started');
}

const _tabIcons = [Icons.menu_book, Icons.local_fire_department, Icons.person];

void main() {
  group('inside the shell', () {
    for (final (location, screen, index) in <(String, Type, int)>[
      ('/home', HomeScreen, 0),
      ('/profile', ProfileScreen, 2),
      ('/profile/settings', SettingsScreen, 2),
      ('/chapter/mark/5', ChapterReaderScreen, 1),
    ]) {
      testWidgets('$location renders $screen with tab $index selected', (
        tester,
      ) async {
        await _pumpApp(tester, location: location);

        expect(find.byType(screen), findsOneWidget);
        expect(find.byType(AppShell), findsOneWidget);
        expect(_selectedIndex(tester), index);
        expect(_location, location);
      });
    }
  });

  group('above the shell', () {
    for (final (location, screen) in <(String, Type)>[
      ('/story/1', StoryReaderScreen),
      ('/quiz/1', QuizScreen),
      ('/completion/1', CompletionScreen),
      ('/sign-in', SignInScreen),
      ('/privacy', PrivacyScreen),
      ('/onboarding/welcome', WelcomeOnboardingScreen),
      ('/onboarding/commitment', CommitmentOnboardingScreen),
      ('/onboarding/sabbath', SabbathOnboardingScreen),
    ]) {
      testWidgets('$location renders $screen without AppShell', (tester) async {
        await _pumpApp(
          tester,
          location: location,
          store: _onboardedStore(
            onboarded: !location.startsWith('/onboarding/'),
          ),
          signInEnabled: true,
        );

        expect(find.byType(screen), findsOneWidget);
        expect(find.byType(AppShell), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
      });
    }
  });

  group('redirects', () {
    testWidgets('/discipline lands on the current chapter', (tester) async {
      await _pumpApp(tester, location: '/discipline');

      expect(_location, '/chapter/mark/5');
      expect(find.byType(ChapterReaderScreen), findsOneWidget);
    });

    testWidgets('/discipline follows the stored current chapter', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/discipline',
        store: _onboardedStore(currentChapter: 9),
      );

      expect(_location, '/chapter/mark/9');
    });

    testWidgets('/discipline falls back to /home when the lookup fails', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/discipline',
        store: _onboardedStore(currentBook: 'Nowhere'),
      );

      expect(_location, '/home');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('/settings redirects to /profile/settings', (tester) async {
      await _pumpApp(tester, location: '/settings');

      expect(_location, '/profile/settings');
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('/ redirects to /home', (tester) async {
      await _pumpApp(tester, location: '/');

      expect(_location, '/home');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('unknown paths redirect to /home', (tester) async {
      await _pumpApp(tester, location: '/does-not-exist');

      expect(_location, '/home');
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('destinations', () {
    for (final size in [_narrow, _wide]) {
      testWidgets('every tab is reachable at ${size.width.toInt()}px', (
        tester,
      ) async {
        await _pumpApp(tester, size: size);

        await tester.tap(_navDestination(Icons.person).first);
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(_selectedIndex(tester), 2);

        await tester.tap(_navDestination(Icons.local_fire_department).first);
        await tester.pumpAndSettle();
        expect(find.byType(ChapterReaderScreen), findsOneWidget);
        expect(_location, '/chapter/mark/5');
        expect(_selectedIndex(tester), 1);

        await tester.tap(_navDestination(Icons.menu_book).first);
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(_selectedIndex(tester), 0);
      });

      for (final location in ['/home', '/profile']) {
        testWidgets(
          'only the shell owns a nav at ${size.width.toInt()}px on $location',
          (tester) async {
            await _pumpApp(tester, size: size, location: location);

            final isNarrow = size == _narrow;
            expect(find.byType(NavigationBar), findsOneWidget);
            expect(
              find.byKey(AppShell.railKey),
              findsNWidgets(isNarrow ? 0 : 1),
            );
            if (!isNarrow) {
              expect(find.byType(NavigationBar), findsOneWidget);
            }
            for (final icon in _tabIcons) {
              expect(_navDestination(icon), findsWidgets);
            }
            // Screens must not add their own bottom nav under the shell's.
            expect(_scaffoldsWithBottomNav(), findsOneWidget);
          },
        );
      }
    }
  });

  group('back and tab state', () {
    testWidgets('popping a full-screen route returns to /home', (tester) async {
      await _pumpApp(tester);

      unawaited(_router.push('/story/1'));
      await tester.pumpAndSettle();
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);

      _router.pop();
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
    });

    testWidgets('profile keeps its settings page across tab switches', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/profile');

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.tap(_navDestination(Icons.menu_book));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);

      await tester.tap(_navDestination(Icons.person));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(_location, '/profile/settings');
    });

    testWidgets('tapping the selected tab returns it to its root', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/profile/settings');

      await tester.tap(_navDestination(Icons.person));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(_location, '/profile');
    });
  });

  group('chapter reader back', () {
    testWidgets('on the Discipline tab root, back lands on /home', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/discipline');
      expect(find.byType(ChapterReaderScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
      expect(_selectedIndex(tester), 0);
    });

    testWidgets('from Home Read, opens the chapter and back returns', (
      tester,
    ) async {
      await _pumpApp(tester);

      final beginReading = find.text('Read');
      await tester.scrollUntilVisible(
        beginReading,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(beginReading);
      await tester.pumpAndSettle();
      await tester.tap(beginReading);
      await tester.pumpAndSettle();

      expect(find.byType(ChapterReaderScreen), findsOneWidget);
      expect(_location, '/chapter/mark/5');
      expect(_selectedIndex(tester), 1);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
    });
  });

  group('discipline tab freshness', () {
    testWidgets('returns to the next chapter after Mark as Read', (
      tester,
    ) async {
      final store = _onboardedStore();
      await _pumpApp(tester, location: '/discipline', store: store);
      expect(_location, '/chapter/mark/5');

      await _tapText(tester, 'Mark as Read');
      expect(store.readDisciplineProgress().currentChapter, 6);

      await tester.tap(_navDestination(Icons.menu_book));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      await tester.tap(_navDestination(Icons.local_fire_department));
      await tester.pumpAndSettle();

      expect(find.byType(ChapterReaderScreen), findsOneWidget);
      expect(find.text('Mark 6'), findsOneWidget);
      expect(_location, '/chapter/mark/6');
      expect(_selectedIndex(tester), 1);
    });
  });

  group('KIN-165 settings back', () {
    testWidgets('Profile, Settings, back returns to /profile', (tester) async {
      await _pumpApp(tester, location: '/profile');

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(_location, '/profile/settings');

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(_location, '/profile');
      expect(_selectedIndex(tester), 2);
    });

    for (final entry in const ['/profile/settings', '/settings']) {
      testWidgets('opened by URL at $entry, back lands on /profile', (
        tester,
      ) async {
        await _pumpApp(tester, location: entry);
        expect(find.byType(SettingsScreen), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.byType(SettingsScreen), findsNothing);
        expect(_location, '/profile');
      });
    }
  });

  group('chapter reader settings gear', () {
    testWidgets('opens settings and back returns to the chapter', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/chapter/mark/5');

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(_location, '/profile/settings');
      expect(_selectedIndex(tester), 2);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.byType(ChapterReaderScreen), findsOneWidget);
      expect(_location, '/chapter/mark/5');
      expect(_selectedIndex(tester), 1);
    });

    testWidgets('reader back still lands on a real screen after the round '
        'trip through Profile and Discipline', (tester) async {
      await _pumpApp(tester, location: '/chapter/mark/5');

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.tap(_navDestination(Icons.person));
      await tester.pumpAndSettle();
      await tester.tap(_navDestination(Icons.local_fire_department));
      await tester.pumpAndSettle();
      expect(find.byType(ChapterReaderScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
      expect(_selectedIndex(tester), 0);
    });
  });

  group('top inset', () {
    testWidgets('chapter reader top bar clears a 47px status inset', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      tester.view.viewPadding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);

      await _pumpApp(tester, location: '/chapter/mark/5');

      final title = tester.getTopLeft(find.text('Mark 5'));
      expect(title.dy, greaterThanOrEqualTo(47));
    });
  });

  group('onboarding gate', () {
    testWidgets('first launch at / shows Welcome without a from', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/',
        store: _onboardedStore(onboarded: false),
      );

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(_location, '/onboarding/welcome');
    });

    testWidgets('walking the steps lands on Home and persists the flag', (
      tester,
    ) async {
      final store = _onboardedStore(onboarded: false);
      await _pumpApp(tester, location: '/', store: store);

      await _tapText(tester, 'CONTINUE');
      expect(find.byType(CommitmentOnboardingScreen), findsOneWidget);
      await _tapText(tester, 'Continue');
      expect(find.byType(SabbathOnboardingScreen), findsOneWidget);
      await _tapText(tester, 'Get Started');

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AppShell), findsOneWidget);
      expect(_location, '/home');
      expect(store.settings.onboardingComplete, isTrue);

      await _pumpApp(tester, location: '/home', store: store);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(WelcomeOnboardingScreen), findsNothing);
    });

    testWidgets('a deep link is parked behind onboarding then opened', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/chapter/mark/5',
        store: _onboardedStore(onboarded: false),
      );

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expect(
        _locationOf(tester, WelcomeOnboardingScreen),
        '/onboarding/welcome?from=%2Fchapter%2Fmark%2F5',
      );

      await _finishOnboarding(tester);

      expect(find.byType(ChapterReaderScreen), findsOneWidget);
      expect(_location, '/chapter/mark/5');
      expect(_selectedIndex(tester), 1);
    });

    testWidgets('the per-route /settings redirect still runs after the gate', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/settings',
        store: _onboardedStore(onboarded: false),
      );

      expect(
        _locationOf(tester, WelcomeOnboardingScreen),
        '/onboarding/welcome?from=%2Fsettings',
      );

      await _finishOnboarding(tester);

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(_location, '/profile/settings');
    });

    testWidgets('an unknown path is parked, then falls back to /home', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/does-not-exist',
        store: _onboardedStore(onboarded: false),
      );
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);

      await _finishOnboarding(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
    });

    testWidgets('"I already have an account" then guest lands on Home', (
      tester,
    ) async {
      final store = _onboardedStore(onboarded: false);
      await _pumpApp(tester, location: '/', store: store, signInEnabled: true);

      await _tapText(tester, 'I already have an account');
      expect(find.byType(SignInScreen), findsOneWidget);
      await _tapText(tester, 'Continue as guest');

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
      expect(store.settings.onboardingComplete, isTrue);

      await _pumpApp(tester, location: '/home', store: store);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('sign-in is reachable directly before onboarding', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/sign-in',
        store: _onboardedStore(onboarded: false),
        signInEnabled: true,
      );

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(_location, '/sign-in');
      expect(find.text('Kaiomen'), findsOneWidget);
      expect(find.text('Kindling'), findsNothing);
    });

    testWidgets('Welcome shows no sign-in entry while sign-in is disabled', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/',
        store: _onboardedStore(onboarded: false),
      );

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expect(find.text('I already have an account'), findsNothing);
    });

    testWidgets('/sign-in goes to Welcome before onboarding when disabled', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/sign-in',
        store: _onboardedStore(onboarded: false),
      );

      expect(find.byType(SignInScreen), findsNothing);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expect(_location, '/onboarding/welcome');
    });

    testWidgets('/sign-in goes to Home after onboarding when disabled', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/sign-in');

      expect(find.byType(SignInScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
    });

    testWidgets('onboarding routes bounce an onboarded user to /home', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/onboarding/commitment?from=%2Fprofile',
      );

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(CommitmentOnboardingScreen), findsNothing);
      expect(_location, '/home');
    });
  });

  group('privacy page', () {
    Future<void> back(WidgetTester tester) async {
      await tester.tap(find.byTooltip(AppStrings.backTooltip));
      await tester.pumpAndSettle();
    }

    testWidgets('opens from Welcome, and back keeps the parked deep link', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/chapter/mark/5',
        store: _onboardedStore(onboarded: false),
      );

      await _tapText(tester, AppStrings.privacyLink);
      expect(find.byType(PrivacyScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);

      await back(tester);
      expect(find.byType(PrivacyScreen), findsNothing);
      expect(
        _locationOf(tester, WelcomeOnboardingScreen),
        '/onboarding/welcome?from=%2Fchapter%2Fmark%2F5',
      );

      await _finishOnboarding(tester);
      expect(_location, '/chapter/mark/5');
    });

    testWidgets('opens from Settings, and back returns there', (tester) async {
      await _pumpApp(tester, location: '/profile/settings');

      await tester.scrollUntilVisible(
        find.text(AppStrings.privacyLink),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await _tapText(tester, AppStrings.privacyLink);
      expect(find.byType(PrivacyScreen), findsOneWidget);

      await back(tester);
      expect(find.byType(PrivacyScreen), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(_location, '/profile/settings');
      expect(_selectedIndex(tester), 2);
    });

    testWidgets('from Settings, the reported address follows the screen', (
      tester,
    ) async {
      // As main.dart sets it, so a pushed page reaches the address bar.
      GoRouter.optionURLReflectsImperativeAPIs = true;
      addTearDown(() => GoRouter.optionURLReflectsImperativeAPIs = false);
      String reported() =>
          _router.routeInformationProvider.value.uri.toString();

      await _pumpApp(tester, location: '/profile');
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(reported(), '/profile/settings');

      await tester.scrollUntilVisible(
        find.text(AppStrings.privacyLink),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await _tapText(tester, AppStrings.privacyLink);
      expect(reported(), '/privacy');

      await back(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(reported(), '/profile/settings');
    });

    testWidgets('by address before onboarding, back lands on Welcome', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/privacy',
        store: _onboardedStore(onboarded: false),
      );
      expect(find.byType(PrivacyScreen), findsOneWidget);
      expect(_location, '/privacy');

      await back(tester);
      expect(
        _locationOf(tester, WelcomeOnboardingScreen),
        '/onboarding/welcome',
      );
    });

    testWidgets('refreshed after Welcome, back still keeps from', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        location: '/onboarding/welcome?from=%2Fprofile',
        store: _onboardedStore(onboarded: false),
      );
      await _tapText(tester, AppStrings.privacyLink);
      final address = _locationOf(tester, PrivacyScreen);

      await _pumpApp(
        tester,
        location: address,
        store: _onboardedStore(onboarded: false),
      );
      expect(find.byType(PrivacyScreen), findsOneWidget);

      await back(tester);
      expect(
        _locationOf(tester, WelcomeOnboardingScreen),
        '/onboarding/welcome?from=%2Fprofile',
      );
    });

    testWidgets('by address after onboarding, back lands on Home', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/privacy');
      expect(find.byType(PrivacyScreen), findsOneWidget);

      await back(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
    });

    testWidgets('an outside address in from is never followed', (tester) async {
      await _pumpApp(tester, location: '/privacy?from=%2F%2Fevil.com');

      await back(tester);
      expect(_location, '/home');
    });
  });

  group('refresh', () {
    for (final (location, screen, resolved) in <(String, Type, String)>[
      ('/home', HomeScreen, '/home'),
      ('/discipline', ChapterReaderScreen, '/chapter/mark/5'),
      ('/chapter/mark/5', ChapterReaderScreen, '/chapter/mark/5'),
      ('/profile', ProfileScreen, '/profile'),
      ('/profile/settings', SettingsScreen, '/profile/settings'),
      ('/story/1', StoryReaderScreen, '/story/1'),
      ('/privacy', PrivacyScreen, '/privacy'),
    ]) {
      testWidgets('a fresh router at $location renders the same screen', (
        tester,
      ) async {
        final store = _onboardedStore();
        await _pumpApp(tester, location: location, store: store);
        expect(find.byType(screen), findsOneWidget);
        expect(_location, resolved);

        await _pumpApp(tester, location: location, store: store);

        expect(find.byType(screen), findsOneWidget);
        expect(_location, resolved);
      });
    }

    testWidgets('a mid-onboarding step survives a refresh', (tester) async {
      final store = _onboardedStore(onboarded: false);
      const step = '/onboarding/sabbath?from=%2Fprofile';
      await _pumpApp(tester, location: step, store: store);
      expect(find.byType(SabbathOnboardingScreen), findsOneWidget);

      await _pumpApp(tester, location: step, store: store);

      expect(find.byType(SabbathOnboardingScreen), findsOneWidget);
      expect(_locationOf(tester, SabbathOnboardingScreen), step);
    });
  });

  group('unknown story', () {
    testWidgets('/story/999 shows not-found, including after a fresh load', (
      tester,
    ) async {
      await _pumpApp(tester, location: '/story/999');
      expect(find.text(AppStrings.storyLoadError), findsOneWidget);
      expect(find.text('The Arrival'), findsNothing);
      expect(find.text(AppStrings.backToHome), findsOneWidget);

      await _pumpApp(tester, location: '/story/999');
      expect(find.text(AppStrings.storyLoadError), findsOneWidget);

      await tester.tap(find.text(AppStrings.backToHome));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
    });

    testWidgets('/story/1 still opens the sample', (tester) async {
      await _pumpApp(tester, location: '/story/1');
      expect(find.text('The Arrival'), findsOneWidget);
      expect(find.textContaining('STORY 1 OF $liveStoryCount'), findsOneWidget);
      expect(find.text(AppStrings.storyLoadError), findsNothing);
    });

    testWidgets('/story/12 shows not-found', (tester) async {
      await _pumpApp(tester, location: '/story/12');
      expect(find.text(AppStrings.storyLoadError), findsOneWidget);
      expect(find.text('The Arrival'), findsNothing);
      expect(find.text(AppStrings.backToHome), findsOneWidget);
    });
  });

  group('history', () {
    testWidgets('a pushed story pops back and then there is nothing to pop', (
      tester,
    ) async {
      await _pumpApp(tester);
      expect(_router.canPop(), isFalse);

      unawaited(_router.push('/story/1'));
      await tester.pumpAndSettle();
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(_router.canPop(), isTrue);

      _router.pop();
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
      expect(_router.canPop(), isFalse);
    });

    testWidgets('go Profile then go Home returns to Home on its own stack', (
      tester,
    ) async {
      await _pumpApp(tester);

      _router.go('/profile');
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(_location, '/profile');

      _router.go('/home');
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_location, '/home');
      expect(_selectedIndex(tester), 0);
      expect(_router.canPop(), isFalse);
    });
  });
}
