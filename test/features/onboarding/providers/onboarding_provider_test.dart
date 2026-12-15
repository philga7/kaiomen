import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/storage_persistence_service.dart';
import 'package:kindling/features/onboarding/providers/onboarding_provider.dart';
import 'package:kindling/features/settings/models/storage_persist_result.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/in_memory_local_store.dart';

ProviderContainer _container(
  InMemoryLocalStore store, {
  StoragePersistenceService? persistence,
}) {
  final container = ProviderContainer(
    overrides: [
      localStoreServiceProvider.overrideWithValue(store),
      if (persistence != null)
        storagePersistenceServiceProvider.overrideWithValue(persistence),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

class _ThrowingSettingsStore extends InMemoryLocalStore {
  _ThrowingSettingsStore();

  @override
  Future<void> writeSettings(UserSettings value) async {
    throw StateError('disk full');
  }
}

/// A store whose settings writes finish only when [flush] lets them, one at
/// a time in the order they were made. A write is visible to [readSettings]
/// only once it finishes, unlike Hive's synchronous in-memory update.
class _DeferredSettingsStore extends InMemoryLocalStore {
  _DeferredSettingsStore({super.settings});

  final _pending = <(UserSettings, Completer<void>)>[];

  @override
  Future<void> writeSettings(UserSettings value) {
    final done = Completer<void>();
    _pending.add((value, done));
    return done.future;
  }

  /// Finishes pending writes oldest first until none are left.
  Future<void> flush() async {
    for (var idle = 0; idle < 5;) {
      await Future<void>.delayed(Duration.zero);
      if (_pending.isEmpty) {
        idle++;
        continue;
      }
      idle = 0;
      final (value, done) = _pending.removeAt(0);
      settings = value;
      done.complete();
    }
  }
}

/// Fails the first settings write, then behaves normally.
class _FailOnceSettingsStore extends InMemoryLocalStore {
  _FailOnceSettingsStore();

  var _failed = false;

  @override
  Future<void> writeSettings(UserSettings value) async {
    if (!_failed) {
      _failed = true;
      throw StateError('disk full');
    }
    settings = value;
  }
}

StoragePersistenceService _grantedPersistence(LocalStoreService store) =>
    StoragePersistenceService(
      store: store,
      persistFn: () async => StoragePersistResult.granted,
    );

void main() {
  group('onboardingProvider', () {
    test('reads false from fresh settings', () {
      final container = _container(InMemoryLocalStore());

      expect(container.read(onboardingProvider), isFalse);
    });

    test('reads true when settings are already complete', () {
      final container = _container(
        InMemoryLocalStore(
          settings: const UserSettings(onboardingComplete: true),
        ),
      );

      expect(container.read(onboardingProvider), isTrue);
    });

    test('complete() persists true and keeps other settings', () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(
          sabbathDay: SabbathDay.friday,
          notificationTime: '21:30',
          theme: ThemePreference.dark,
        ),
      );
      final container = _container(
        store,
        persistence: StoragePersistenceService(
          store: store,
          persistFn: () async => StoragePersistResult.granted,
        ),
      );
      expect(container.read(onboardingProvider), isFalse);

      await container.read(onboardingProvider.notifier).complete();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(onboardingProvider), isTrue);
      expect(store.settings.onboardingComplete, isTrue);
      expect(store.settings.sabbathDay, SabbathDay.friday);
      expect(store.settings.notificationTime, '21:30');
      expect(store.settings.theme, ThemePreference.dark);
      expect(store.settings.storagePersistResult, StoragePersistResult.granted);
    });

    test('complete() reports and keeps incomplete when write fails', () async {
      final store = _ThrowingSettingsStore();
      final container = _container(store);
      final reported = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = previous);

      await container.read(onboardingProvider.notifier).complete();

      expect(container.read(onboardingProvider), isFalse);
      expect(reported, isNotEmpty);
      expect(reported.first.exception, isA<StateError>());
    });
  });

  group('complete() shares the settings write queue', () {
    // The rest-day step calls setSabbathDay(...) then complete() back to
    // back. The store here shows a write only once it finishes, so the
    // result depends on the queue, not on Hive updating memory first.
    for (final (label, picked) in <(String, SabbathDay?)>[
      ('Get Started saves the picked day', SabbathDay.saturday),
      ('No thanks saves no rest day (-1)', null),
    ]) {
      test(label, () async {
        final store = _DeferredSettingsStore(
          settings: const UserSettings(sabbathDay: SabbathDay.friday),
        );
        final container = _container(
          store,
          persistence: _grantedPersistence(store),
        );

        container.read(settingsProvider.notifier).setSabbathDay(picked);
        final completed = container
            .read(onboardingProvider.notifier)
            .complete();
        await store.flush();
        await completed;
        await store.flush();

        expect(container.read(onboardingProvider), isTrue);
        expect(store.settings.onboardingComplete, isTrue);
        expect(store.settings.sabbathDay, picked);
        expect(
          store.settings.toMap()['sabbath_day'],
          picked == null ? -1 : picked.index,
        );
      });
    }

    test(
      'a failed complete() write is reported and later writes still run',
      () async {
        final store = _FailOnceSettingsStore();
        final container = _container(store);
        final reported = <FlutterErrorDetails>[];
        final previous = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = previous);

        await container.read(onboardingProvider.notifier).complete();
        container
            .read(settingsProvider.notifier)
            .setSabbathDay(SabbathDay.monday);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(container.read(onboardingProvider), isFalse);
        expect(reported, hasLength(1));
        expect(reported.single.exception, isA<StateError>());
        expect(store.settings.sabbathDay, SabbathDay.monday);
      },
    );
  });

  group('onboardingExitLocation', () {
    for (final (from, expected) in <(String?, String)>[
      (null, '/home'),
      ('', '/home'),
      ('/home', '/home'),
      ('/chapter/mark/5', '/chapter/mark/5'),
      ('/profile/settings', '/profile/settings'),
      ('/chapter/mark/5?verse=3', '/chapter/mark/5?verse=3'),
      ('//evil.com', '/home'),
      ('https://evil.com', '/home'),
      ('javascript:alert(1)', '/home'),
      ('/\\evil.com', '/home'),
      ('/.//evil.com', '/home'),
      ('/..//evil.com', '/home'),
      ('/\t/evil.com', '/home'),
      ('/\n/evil.com', '/home'),
      ('/\r/evil.com', '/home'),
      ('/chapter/../onboarding/sabbath', '/home'),
      ('/chapter/mark/../../profile', '/profile'),
      ('evil', '/home'),
      ('/onboarding/sabbath', '/home'),
      ('/onboarding', '/home'),
      ('/sign-in', '/home'),
      ('/sign-in?from=/profile', '/home'),
    ]) {
      test('${from == null ? 'null' : "'$from'"} -> $expected', () {
        expect(onboardingExitLocation(from), expected);
      });
    }
  });

  test('encoded backslash stays an in-app path', () {
    final result = onboardingExitLocation('/%5Cevil.com');

    expect(result, startsWith('/'));
    expect(result, isNot(startsWith('//')));
  });

  group('onboardingStepLocation', () {
    test('omits from when there is none', () {
      expect(
        onboardingStepLocation('/onboarding/commitment', null),
        '/onboarding/commitment',
      );
    });

    test('carries from as an encoded query parameter', () {
      expect(
        onboardingStepLocation('/sign-in', '/chapter/mark/5'),
        '/sign-in?from=%2Fchapter%2Fmark%2F5',
      );
    });
  });
}
