import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/onboarding/providers/onboarding_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/in_memory_local_store.dart';

ProviderContainer _container(InMemoryLocalStore store) {
  final container = ProviderContainer(
    overrides: [localStoreServiceProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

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
      final container = _container(store);
      expect(container.read(onboardingProvider), isFalse);

      await container.read(onboardingProvider.notifier).complete();

      expect(container.read(onboardingProvider), isTrue);
      expect(store.settings.onboardingComplete, isTrue);
      expect(store.settings.sabbathDay, SabbathDay.friday);
      expect(store.settings.notificationTime, '21:30');
      expect(store.settings.theme, ThemePreference.dark);
    });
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
