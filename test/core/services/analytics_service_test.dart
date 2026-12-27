import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/onboarding/providers/onboarding_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../support/fake_analytics_backend.dart';
import '../../support/fake_auth_backend.dart';
import '../../support/in_memory_local_store.dart';

const _site = 'kaiomen.informedcrew.com';
const _open = UserSettings(onboardingComplete: true, privacyNoticeSeen: true);

/// Lets pending futures run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

/// Fails every settings write until [failing] is cleared.
class _FailingStore extends InMemoryLocalStore {
  _FailingStore({super.settings});

  bool failing = true;

  @override
  Future<void> writeSettings(UserSettings value) async {
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (failing) throw StateError('write failed');
    await super.writeSettings(value);
  }
}

/// Reads settings once for onboarding and once for the switch, then throws.
class _UnreadableNoticeStore extends InMemoryLocalStore {
  _UnreadableNoticeStore() : super(settings: _open);

  int _reads = 0;

  @override
  UserSettings readSettings() =>
      ++_reads > 1 ? throw StateError('unreadable') : settings;
}

void main() {
  group('events', () {
    // The table in the KIN-93 plan. KIN-36 to KIN-39 wire these methods.
    final table = <String, (void Function(AnalyticsService), String, Map)>{
      'onboardingComplete': (
        (a) => a.onboardingComplete(timeMinutes: 5, sabbathSet: true),
        'onboarding_complete',
        {'time_minutes': 5, 'sabbath_set': 1},
      ),
      'onboardingComplete with no time picked and no rest day': (
        (a) => a.onboardingComplete(sabbathSet: false),
        'onboarding_complete',
        {'sabbath_set': 0},
      ),
      'signIn': (
        (a) => a.signIn(method: 'google'),
        'sign_in',
        {'method': 'google'},
      ),
      'storyStarted': (
        (a) => a.storyStarted(storyId: 1, storyTitle: 'The Arrival'),
        'story_started',
        {'story_id': 1, 'story_title': 'The Arrival'},
      ),
      'storyCompleted': (
        (a) => a.storyCompleted(storyId: 1, quizScore: 2),
        'story_completed',
        {'story_id': 1, 'quiz_score': 2},
      ),
      'chapterRead': (
        (a) => a.chapterRead(book: 'Mark', chapter: 5, plan: 'discipline'),
        'chapter_read',
        {'book': 'Mark', 'chapter': 5, 'plan': 'discipline'},
      ),
      'streakExtended': (
        (a) => a.streakExtended(streakCount: 3),
        'streak_extended',
        {'streak_count': 3},
      ),
      'streakBroken': (
        (a) => a.streakBroken(streakCount: 9),
        'streak_broken',
        {'streak_count': 9},
      ),
      'graceResetUsed': (
        (a) => a.graceResetUsed(streakCount: 4),
        'grace_reset_used',
        {'streak_count': 4},
      ),
      'milestoneReached': (
        (a) => a.milestoneReached(days: 7),
        'milestone_reached',
        {'days': 7},
      ),
    };

    for (final MapEntry(key: method, value: (send, name, parameters))
        in table.entries) {
      test('$method sends exactly $name', () async {
        final backend = FakeAnalyticsBackend();
        send(
          AnalyticsService(
            ready: Future.value(),
            backend: backend,
            isAllowed: () => true,
          ),
        );
        await _settle();

        final (sentName, sentParameters) = backend.events.single;
        expect(sentName, name);
        expect(sentParameters, parameters);
        expect(
          sentParameters.values,
          everyElement(anyOf(isA<String>(), isA<num>())),
        );
      });
    }
  });

  group('waiting for Firebase', () {
    late FakeAnalyticsBackend backend;
    late Completer<void> ready;
    late bool allowed;
    late AnalyticsService analytics;

    setUp(() {
      backend = FakeAnalyticsBackend();
      ready = Completer();
      allowed = true;
      analytics = AnalyticsService(
        ready: ready.future,
        backend: backend,
        isAllowed: () => allowed,
        timeout: const Duration(milliseconds: 20),
      );
    });

    test('sends nothing before it is ready, then starts and sends', () async {
      analytics
        ..syncCollection()
        ..milestoneReached(days: 7);
      await _settle();
      expect(backend.calls, isEmpty);

      ready.complete();
      await _settle();
      expect(backend.calls.first, true);
      expect(backend.calls, hasLength(2));
      expect(backend.events.single.$1, 'milestone_reached');
    });

    test('switched off while waiting sends nothing', () async {
      analytics
        ..syncCollection()
        ..milestoneReached(days: 7);
      allowed = false;
      analytics.syncCollection();
      ready.complete();
      await _settle();

      expect(backend.calls, isEmpty);
    });

    test('an event from while the gate was closed is never sent', () async {
      allowed = false;
      analytics.milestoneReached(days: 7);
      allowed = true;
      ready.complete();
      await _settle();

      expect(backend.calls, isEmpty);
    });

    test('gives up after the timeout and drops the event', () async {
      analytics
        ..syncCollection()
        ..milestoneReached(days: 7);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      ready.complete();
      await _settle();
      expect(backend.calls, isEmpty);

      // The next event finds Firebase ready, so it starts analytics first.
      analytics.milestoneReached(days: 30);
      await _settle();
      expect(backend.calls.first, true);
      expect(backend.events.single.$2, {'days': 30});
    });

    test('a failed start of Firebase is swallowed', () async {
      ready.completeError(StateError('no Firebase'));
      analytics
        ..syncCollection()
        ..milestoneReached(days: 7);
      await _settle();

      expect(backend.calls, isEmpty);
    });

    test('an error from the backend is swallowed', () async {
      backend.error = StateError('blocked');
      ready.complete();
      analytics
        ..syncCollection()
        ..milestoneReached(days: 7);
      await _settle();
      allowed = false;
      analytics.syncCollection();
      await _settle();

      expect(backend.calls.first, true);
      expect(backend.events, hasLength(1));
      expect(backend.calls.last, false);
    });

    test('an error from the gate is swallowed and sends nothing', () async {
      final broken = AnalyticsService(
        ready: Future.value(),
        backend: backend,
        isAllowed: () => throw StateError('no settings'),
      );
      broken
        ..syncCollection()
        ..milestoneReached(days: 7);
      await _settle();

      expect(backend.calls, isEmpty);
    });
  });

  group('the gate', () {
    late FakeAnalyticsBackend backend;

    ProviderContainer container({
      String host = _site,
      UserSettings settings = _open,
      InMemoryLocalStore? store,
      Future<void>? ready,
    }) {
      backend = FakeAnalyticsBackend();
      final container = ProviderContainer(
        overrides: [
          siteHostProvider.overrideWithValue(host),
          localStoreServiceProvider.overrideWithValue(
            store ?? InMemoryLocalStore(settings: settings),
          ),
          firebaseReadyProvider.overrideWithValue(ready ?? Future.value()),
          analyticsBackendProvider.overrideWithValue(backend),
          authBackendProvider.overrideWithValue(FakeAuthBackend()),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    /// Runs the app-level start, then every event.
    Future<void> useEverything(ProviderContainer container) async {
      container.listen(analyticsCollectionProvider, (_, _) {});
      container.read(analyticsServiceProvider)
        ..onboardingComplete(timeMinutes: 10, sabbathSet: true)
        ..signIn(method: 'google')
        ..storyStarted(storyId: 1, storyTitle: 'The Arrival')
        ..storyCompleted(storyId: 1, quizScore: 2)
        ..chapterRead(book: 'Mark', chapter: 5, plan: 'discipline')
        ..streakExtended(streakCount: 1)
        ..streakBroken(streakCount: 1)
        ..graceResetUsed(streakCount: 1)
        ..milestoneReached(days: 7);
      await _settle();
    }

    test('open: starts once, then sends every event', () async {
      await useEverything(container());

      expect(backend.calls.first, true);
      expect(backend.calls.whereType<bool>(), hasLength(1));
      expect(backend.events, hasLength(9));
    });

    for (final host in [
      'localhost',
      '127.0.0.1',
      '',
      'kaiomen.example.workers.dev',
      'preview.kaiomen.informedcrew.com',
      'kaiomen.informedcrew.com.example.com',
    ]) {
      test('closed on the site "$host": no backend call', () async {
        await useEverything(container(host: host));
        expect(backend.calls, isEmpty);
      });
    }

    for (final (name, settings) in [
      ('before onboarding', const UserSettings(privacyNoticeSeen: true)),
      (
        'when the notice was never seen',
        const UserSettings(onboardingComplete: true),
      ),
      ('when the switch is off', _open.copyWith(analyticsEnabled: false)),
    ]) {
      test('closed $name: no backend call', () async {
        await useEverything(container(settings: settings));
        expect(backend.calls, isEmpty);
      });
    }

    test('the site is the address of the page', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(siteHostProvider), Uri.base.host);
    });

    test('switching off stops the very next event, and on resumes', () async {
      final app = container();
      app.listen(analyticsCollectionProvider, (_, _) {});
      final analytics = app.read(analyticsServiceProvider);
      final settings = app.read(settingsProvider.notifier);
      await _settle();
      expect(backend.calls, [true]);

      settings.setAnalyticsEnabled(false);
      analytics.milestoneReached(days: 7);
      await _settle();
      expect(backend.calls, [true, false]);

      settings.setAnalyticsEnabled(true);
      await _settle();
      expect(backend.calls, [true, false, true]);
      analytics.milestoneReached(days: 7);
      await _settle();
      expect(backend.events, hasLength(1));
    });

    test('another settings change does not start it again', () async {
      final app = container();
      app.listen(analyticsCollectionProvider, (_, _) {});
      await _settle();
      app.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await _settle();

      expect(backend.calls, [true]);
    });

    test('onboarding in this visit opens it, in time for an event', () async {
      final app = container(settings: const UserSettings());
      app.listen(analyticsCollectionProvider, (_, _) {});
      await _settle();
      expect(backend.calls, isEmpty);

      app.read(onboardingProvider.notifier).markNoticeSeen();
      await app.read(onboardingProvider.notifier).complete();
      app
          .read(analyticsServiceProvider)
          .onboardingComplete(timeMinutes: 5, sabbathSet: true);
      await _settle();

      expect(backend.calls.first, true);
      expect(backend.calls.whereType<bool>(), hasLength(1));
      expect(backend.events.single.$1, 'onboarding_complete');
    });

    test('switched off before onboarding ends: never starts', () async {
      final app = container(settings: const UserSettings());
      app.listen(analyticsCollectionProvider, (_, _) {});
      app.read(settingsProvider.notifier).setAnalyticsEnabled(false);
      app.read(onboardingProvider.notifier).markNoticeSeen();
      await app.read(onboardingProvider.notifier).complete();
      await _settle();

      expect(backend.calls, isEmpty);
    });

    test('settings that cannot be read keep it closed', () {
      final app = container(store: _UnreadableNoticeStore());
      expect(app.read(analyticsAllowedProvider), isFalse);
    });

    group('a settings save that fails', () {
      late List<FlutterErrorDetails> reported;

      setUp(() {
        reported = [];
        final original = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = original);
      });

      Future<void> rolledBack() =>
          Future<void>.delayed(const Duration(milliseconds: 20));

      test('switching off rolls back to on: collection is on again', () async {
        final app = container(store: _FailingStore(settings: _open));
        app.listen(analyticsCollectionProvider, (_, _) {});
        await _settle();

        app.read(settingsProvider.notifier).setAnalyticsEnabled(false);
        await rolledBack();

        expect(reported, hasLength(1));
        expect(app.read(settingsProvider).analyticsEnabled, isTrue);
        expect(backend.calls, [true, false, true]);
      });

      test('switching on rolls back to off: collection ends off', () async {
        final app = container(
          store: _FailingStore(
            settings: _open.copyWith(analyticsEnabled: false),
          ),
        );
        app.listen(analyticsCollectionProvider, (_, _) {});
        await _settle();

        app.read(settingsProvider.notifier).setAnalyticsEnabled(true);
        await rolledBack();
        app.read(analyticsServiceProvider).milestoneReached(days: 7);
        await _settle();

        expect(app.read(settingsProvider).analyticsEnabled, isFalse);
        expect(backend.calls, [true, false]);
      });

      test('finishing onboarding: stays closed', () async {
        final app = container(
          store: _FailingStore(settings: const UserSettings()),
        );
        app.listen(analyticsCollectionProvider, (_, _) {});
        await app.read(onboardingProvider.notifier).complete();
        await _settle();

        expect(reported, hasLength(1));
        expect(backend.calls, isEmpty);
      });
    });

    group('in the app', () {
      Future<void> pumpApp(
        WidgetTester tester,
        ProviderContainer container, {
        String location = '/',
      }) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // The default test font is far wider than the app's; layout is not
        // under test.
        final originalOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          if (details.exception.toString().contains('overflowed')) return;
          originalOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = originalOnError);
        tester.platformDispatcher.defaultRouteNameTestValue = location;
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

        await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: const App()),
        );
        await tester.pumpAndSettle();
      }

      Future<void> finishOnboarding(WidgetTester tester) async {
        final button = find.text('Get Started');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
      }

      testWidgets('starts at launch for a reader who onboarded', (
        tester,
      ) async {
        await pumpApp(tester, container());
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(backend.calls, [true]);
      });

      testWidgets('starts when onboarding from Welcome ends in this visit', (
        tester,
      ) async {
        final app = container(settings: const UserSettings());
        await pumpApp(tester, app, location: '/onboarding/welcome');
        await tester.tap(find.text('CONTINUE'));
        await tester.pumpAndSettle();
        app.read(routerProvider).go('/onboarding/sabbath');
        await tester.pumpAndSettle();
        expect(backend.calls, isEmpty);

        await finishOnboarding(tester);
        expect(backend.calls.first, true);
        expect(backend.calls.whereType<bool>(), hasLength(1));
      });

      for (final step in ['commitment', 'sabbath']) {
        testWidgets('never starts for a reader who opened $step directly', (
          tester,
        ) async {
          final app = container(settings: const UserSettings());
          await pumpApp(tester, app, location: '/onboarding/$step');
          app.read(routerProvider).go('/onboarding/sabbath');
          await tester.pumpAndSettle();

          await finishOnboarding(tester);
          expect(backend.calls, isEmpty);
        });
      }

      testWidgets('follows the switch in Settings', (tester) async {
        await pumpApp(tester, container(), location: '/profile/settings');
        final toggle = find.text('Share how you use Kaiomen');
        await tester.scrollUntilVisible(
          toggle,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(backend.calls, [true, false]);

        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(backend.calls, [true, false, true]);
      });

      testWidgets('Home still opens when Firebase never starts', (
        tester,
      ) async {
        await pumpApp(
          tester,
          container(
            settings: const UserSettings(),
            ready: Completer<void>().future,
          ),
          location: '/onboarding/sabbath',
        );
        await finishOnboarding(tester);
        await tester.pump(const Duration(seconds: 15));

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(backend.calls, isEmpty);
      });

      testWidgets('Home still opens when analytics throws', (tester) async {
        final app = container();
        backend.error = StateError('blocked');
        await pumpApp(tester, app);

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(backend.calls, [true]);
      });
    });
  });
}
