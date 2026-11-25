import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/features/settings/models/storage_persist_result.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/in_memory_local_store.dart';

void main() {
  test('a missing Hive theme stays on system', () {
    final container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(InMemoryLocalStore()),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(settingsProvider).themeMode, ThemeMode.system);
  });

  test(
    'theme mode follows Hive and writes back without clobbering settings',
    () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(
          theme: ThemePreference.dark,
          onboardingComplete: true,
        ),
      );
      final container = ProviderContainer(
        overrides: [localStoreServiceProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);

      expect(container.read(settingsProvider).themeMode, ThemeMode.dark);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      await pumpEventQueue();

      expect(store.settings.theme, ThemePreference.light);
      expect(store.settings.onboardingComplete, isTrue);
      expect(container.read(settingsProvider).themeMode, ThemeMode.light);
    },
  );

  group('persistence', () {
    final seeded = UserSettings(
      onboardingComplete: true,
      storagePersistResult: StoragePersistResult.values.last,
      guestNudgeHomeDismissedAt: DateTime.utc(2026, 11, 1),
      theme: ThemePreference.dark,
    );

    ProviderContainer containerFor(InMemoryLocalStore store) {
      final c = ProviderContainer(
        overrides: [localStoreServiceProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      return c;
    }

    void expectOthersUntouched(UserSettings s) {
      expect(s.onboardingComplete, isTrue);
      expect(s.storagePersistResult, seeded.storagePersistResult);
      expect(s.guestNudgeHomeDismissedAt, seeded.guestNudgeHomeDismissedAt);
    }

    test('setSabbathDay writes only its field', () async {
      final store = InMemoryLocalStore(settings: seeded);
      containerFor(
        store,
      ).read(settingsProvider.notifier).setSabbathDay(SabbathDay.wednesday);
      await pumpEventQueue();

      expect(store.settings.sabbathDay, SabbathDay.wednesday);
      expect(store.settings.theme, ThemePreference.dark);
      expect(store.settings.notificationTime, '07:00');
      expectOthersUntouched(store.settings);
    });

    test('setNotificationTime writes zero-padded HH:mm only', () async {
      final store = InMemoryLocalStore(settings: seeded);
      containerFor(store)
          .read(settingsProvider.notifier)
          .setNotificationTime(const TimeOfDay(hour: 6, minute: 5));
      await pumpEventQueue();

      expect(store.settings.notificationTime, '06:05');
      expect(store.settings.theme, ThemePreference.dark);
      expectOthersUntouched(store.settings);
    });

    test('setReadingPlan writes only its field', () async {
      final store = InMemoryLocalStore(settings: seeded);
      containerFor(
        store,
      ).read(settingsProvider.notifier).setReadingPlan(ReadingPlan.discipline);
      await pumpEventQueue();

      expect(store.settings.readingPlan, ReadingPlan.discipline);
      expect(store.settings.theme, ThemePreference.dark);
      expectOthersUntouched(store.settings);
    });

    test('a synchronous burst of all four setters stores all four', () async {
      final store = InMemoryLocalStore(settings: seeded);
      final notifier = containerFor(store).read(settingsProvider.notifier);
      notifier.setSabbathDay(SabbathDay.friday);
      notifier.setNotificationTime(const TimeOfDay(hour: 21, minute: 30));
      notifier.setThemeMode(ThemeMode.light);
      notifier.setReadingPlan(ReadingPlan.discipline);
      await pumpEventQueue();

      expect(store.settings.sabbathDay, SabbathDay.friday);
      expect(store.settings.notificationTime, '21:30');
      expect(store.settings.theme, ThemePreference.light);
      expect(store.settings.readingPlan, ReadingPlan.discipline);
      expectOthersUntouched(store.settings);
    });

    test('an outside write between setter calls survives', () async {
      final store = InMemoryLocalStore();
      final notifier = containerFor(store).read(settingsProvider.notifier);
      notifier.setSabbathDay(SabbathDay.monday);
      await pumpEventQueue();
      store.settings = store.settings.copyWith(onboardingComplete: true);
      notifier.setReadingPlan(ReadingPlan.discipline);
      await pumpEventQueue();

      expect(store.settings.onboardingComplete, isTrue);
      expect(store.settings.sabbathDay, SabbathDay.monday);
      expect(store.settings.readingPlan, ReadingPlan.discipline);
    });

    test(
      'a failed write is reported, leaves the field, keeps the chain',
      () async {
        final reported = <FlutterErrorDetails>[];
        final original = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = original);

        final store = _FailOnceStore();
        final notifier = containerFor(store).read(settingsProvider.notifier);
        notifier.setSabbathDay(SabbathDay.thursday);
        await pumpEventQueue();

        expect(reported, hasLength(1));
        expect(store.settings.sabbathDay, SabbathDay.sunday);

        notifier.setReadingPlan(ReadingPlan.discipline);
        await pumpEventQueue();
        expect(reported, hasLength(1));
        expect(store.settings.readingPlan, ReadingPlan.discipline);
      },
    );

    test('build reads all four values back', () {
      final store = InMemoryLocalStore(
        settings: const UserSettings(
          sabbathDay: SabbathDay.wednesday,
          notificationTime: '21:30',
          readingPlan: ReadingPlan.discipline,
          theme: ThemePreference.dark,
        ),
      );
      final state = containerFor(store).read(settingsProvider);

      expect(state.sabbathDay, SabbathDay.wednesday);
      expect(state.notificationTime, const TimeOfDay(hour: 21, minute: 30));
      expect(state.readingPlan, ReadingPlan.discipline);
      expect(state.themeMode, ThemeMode.dark);
    });

    test(
      'setSabbathDay(null) writes no rest day and leaves the rest',
      () async {
        final store = InMemoryLocalStore(
          settings: const UserSettings(
            onboardingComplete: true,
            sabbathDay: SabbathDay.tuesday,
            theme: ThemePreference.dark,
            notificationTime: '21:30',
            readingPlan: ReadingPlan.discipline,
          ),
        );
        final notifier = containerFor(store).read(settingsProvider.notifier);

        notifier.setSabbathDay(null);
        await pumpEventQueue();

        expect(store.settings.sabbathDay, isNull);
        expect(sabbathDayToStorage(store.settings.sabbathDay), -1);
        expect(store.settings.onboardingComplete, isTrue);
        expect(store.settings.theme, ThemePreference.dark);
        expect(store.settings.notificationTime, '21:30');
        expect(store.settings.readingPlan, ReadingPlan.discipline);
        expect(notifier.state.sabbathDay, isNull);

        notifier.setSabbathDay(SabbathDay.friday);
        await pumpEventQueue();
        expect(store.settings.sabbathDay, SabbathDay.friday);
        expect(notifier.state.sabbathDay, SabbathDay.friday);
      },
    );

    test('a stored no rest day reads back as null, a stored day as itself', () {
      final none = InMemoryLocalStore(
        settings: const UserSettings(sabbathDay: null),
      );
      expect(containerFor(none).read(settingsProvider).sabbathDay, isNull);

      final wed = InMemoryLocalStore(
        settings: const UserSettings(sabbathDay: SabbathDay.wednesday),
      );
      expect(
        containerFor(wed).read(settingsProvider).sabbathDay,
        SabbathDay.wednesday,
      );
    });

    test('a burst with null and a day among other setters keeps all', () async {
      final store = InMemoryLocalStore(settings: seeded);
      final notifier = containerFor(store).read(settingsProvider.notifier);
      notifier.setSabbathDay(SabbathDay.friday);
      notifier.setSabbathDay(null);
      notifier.setThemeMode(ThemeMode.light);
      notifier.setReadingPlan(ReadingPlan.discipline);
      await pumpEventQueue();

      expect(store.settings.sabbathDay, isNull);
      expect(store.settings.theme, ThemePreference.light);
      expect(store.settings.readingPlan, ReadingPlan.discipline);
      expectOthersUntouched(store.settings);

      notifier.setNotificationTime(const TimeOfDay(hour: 8, minute: 15));
      notifier.setSabbathDay(SabbathDay.monday);
      await pumpEventQueue();
      expect(store.settings.sabbathDay, SabbathDay.monday);
      expect(store.settings.notificationTime, '08:15');
      expect(store.settings.theme, ThemePreference.light);
    });

    test('a malformed or missing time falls back to 07:00', () {
      for (final raw in ['7pm', '25:00', '07:61', '']) {
        final store = InMemoryLocalStore(
          settings: UserSettings(notificationTime: raw),
        );
        expect(
          containerFor(store).read(settingsProvider).notificationTime,
          const TimeOfDay(hour: 7, minute: 0),
          reason: raw,
        );
      }
    });

    test('the SettingsState default matches the stored default', () {
      final parts = const UserSettings().notificationTime.split(':');
      expect(
        const SettingsState().notificationTime,
        TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
      );
      expect(defaultNotificationTime, '07:00');
      expect(
        UserSettings.fromMap({}).notificationTime,
        defaultNotificationTime,
      );
    });
  });
}

class _FailOnceStore extends InMemoryLocalStore {
  bool _failed = false;

  @override
  Future<void> writeSettings(UserSettings value) async {
    if (!_failed) {
      _failed = true;
      throw StateError('write failed');
    }
    await super.writeSettings(value);
  }
}
