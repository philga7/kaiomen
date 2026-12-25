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

    test('setAnalyticsEnabled writes only its field', () async {
      final store = InMemoryLocalStore(settings: seeded);
      final container = containerFor(store);
      expect(container.read(settingsProvider).analyticsEnabled, isTrue);

      container.read(settingsProvider.notifier).setAnalyticsEnabled(false);
      expect(container.read(settingsProvider).analyticsEnabled, isFalse);
      await pumpEventQueue();

      expect(store.settings.analyticsEnabled, isFalse);
      expect(store.settings.privacyNoticeSeen, isFalse);
      expect(store.settings.theme, ThemePreference.dark);
      expectOthersUntouched(store.settings);
      // A relaunch reads it back.
      expect(
        containerFor(store).read(settingsProvider).analyticsEnabled,
        isFalse,
      );
    });

    test('a synchronous burst of all five setters stores all five', () async {
      final store = InMemoryLocalStore(settings: seeded);
      final notifier = containerFor(store).read(settingsProvider.notifier);
      notifier.setSabbathDay(SabbathDay.friday);
      notifier.setNotificationTime(const TimeOfDay(hour: 21, minute: 30));
      notifier.setThemeMode(ThemeMode.light);
      notifier.setReadingPlan(ReadingPlan.discipline);
      notifier.setAnalyticsEnabled(false);
      await pumpEventQueue();

      expect(store.settings.analyticsEnabled, isFalse);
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

  group('rollback after a failed write', () {
    const stored = UserSettings(
      onboardingComplete: true,
      sabbathDay: SabbathDay.tuesday,
      notificationTime: '21:30',
      theme: ThemePreference.dark,
      readingPlan: ReadingPlan.discipline,
      analyticsEnabled: false,
    );
    const storedState = (
      SabbathDay.tuesday,
      TimeOfDay(hour: 21, minute: 30),
      ThemeMode.dark,
      ReadingPlan.discipline,
      false,
    );

    late List<FlutterErrorDetails> reported;

    setUp(() {
      reported = [];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = original);
    });

    ProviderContainer containerFor(LocalStoreService store) {
      final c = ProviderContainer(
        overrides: [localStoreServiceProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      return c;
    }

    (SabbathDay?, TimeOfDay, ThemeMode, ReadingPlan, bool) fields(
      ProviderContainer container,
    ) {
      final s = container.read(settingsProvider);
      return (
        s.sabbathDay,
        s.notificationTime,
        s.themeMode,
        s.readingPlan,
        s.analyticsEnabled,
      );
    }

    final setters = <String, void Function(SettingsNotifier)>{
      'setSabbathDay': (n) => n.setSabbathDay(SabbathDay.friday),
      'setSabbathDay(null)': (n) => n.setSabbathDay(null),
      'setNotificationTime': (n) =>
          n.setNotificationTime(const TimeOfDay(hour: 6, minute: 5)),
      'setThemeMode': (n) => n.setThemeMode(ThemeMode.light),
      'setReadingPlan': (n) => n.setReadingPlan(ReadingPlan.bigStory),
      'setAnalyticsEnabled': (n) => n.setAnalyticsEnabled(true),
    };

    for (final MapEntry(key: name, value: set) in setters.entries) {
      test('$name goes back to the stored value', () async {
        final store = _FailingStore({0}, settings: stored);
        final container = containerFor(store);

        set(container.read(settingsProvider.notifier));
        expect(fields(container), isNot(storedState));
        await pumpEventQueue();

        expect(fields(container), storedState);
        expect(store.settings.toMap(), stored.toMap());
        expect(reported.single.exception, isA<StateError>());

        // The next write for the same field still persists.
        set(container.read(settingsProvider.notifier));
        final changed = fields(container);
        await pumpEventQueue();
        expect(fields(container), changed);
        expect(fields(containerFor(store)), changed);
        expect(reported, hasLength(1));
      });

      test('a failed $name leaves the other fields alone', () async {
        final store = _FailingStore({0}, settings: stored);
        final container = containerFor(store);
        final notifier = container.read(settingsProvider.notifier);

        set(notifier);
        for (final other in setters.entries) {
          final sameField = other.key.split('(').first == name.split('(').first;
          if (!sameField) other.value(notifier);
        }
        await pumpEventQueue();

        final sabbath = name.startsWith('setSabbathDay');
        expect(fields(container), (
          sabbath ? SabbathDay.tuesday : null,
          name == 'setNotificationTime'
              ? const TimeOfDay(hour: 21, minute: 30)
              : const TimeOfDay(hour: 6, minute: 5),
          name == 'setThemeMode' ? ThemeMode.dark : ThemeMode.light,
          name == 'setReadingPlan'
              ? ReadingPlan.discipline
              : ReadingPlan.bigStory,
          name != 'setAnalyticsEnabled',
        ));
        expect(fields(containerFor(store)), fields(container));
        expect(reported, hasLength(1));
      });
    }

    test('a stored no rest day comes back as null', () async {
      final store = _FailingStore({
        0,
      }, settings: const UserSettings(sabbathDay: null));
      final container = containerFor(store);

      container
          .read(settingsProvider.notifier)
          .setSabbathDay(SabbathDay.friday);
      await pumpEventQueue();

      expect(container.read(settingsProvider).sabbathDay, isNull);
      expect(store.settings.sabbathDay, isNull);
    });

    // Theme changes in one burst, starting from dark. Each case lists which
    // writes fail; the state must always end on what the store holds.
    final bursts = <String, (Set<int>, List<ThemeMode>, ThemePreference)>{
      'an older failure does not undo a newer change': (
        {0},
        [ThemeMode.light, ThemeMode.system],
        ThemePreference.system,
      ),
      'an older failure does not undo a newer change to the same value': (
        {0},
        [ThemeMode.light, ThemeMode.system, ThemeMode.light],
        ThemePreference.light,
      ),
      'a failure goes back to a change saved just before it': (
        {1},
        [ThemeMode.light, ThemeMode.system],
        ThemePreference.light,
      ),
      'a middle failure is ignored once a newer change saves': (
        {1},
        [ThemeMode.light, ThemeMode.dark, ThemeMode.system],
        ThemePreference.system,
      ),
      'two failures in a row go back to the stored value': (
        {0, 1},
        [ThemeMode.light, ThemeMode.system],
        ThemePreference.dark,
      ),
    };

    for (final MapEntry(key: name, value: (failOn, modes, expected))
        in bursts.entries) {
      test(name, () async {
        final store = _FailingStore(failOn, settings: stored);
        final container = containerFor(store);
        final seen = <ThemeMode>[];
        container.listen(
          settingsProvider,
          (_, next) => seen.add(next.themeMode),
        );

        modes.forEach(container.read(settingsProvider.notifier).setThemeMode);
        await pumpEventQueue();

        expect(store.settings.theme, expected);
        expect(container.read(settingsProvider).themeMode.name, expected.name);
        expect(reported, hasLength(failOn.length));
        // The burst shows every pick; only a rollback adds one more.
        expect(seen, [
          ...modes,
          if (modes.last.name != expected.name)
            ThemeMode.values.byName(expected.name),
        ]);
      });
    }

    test('a write that saved before throwing keeps the new value', () async {
      final store = _FailingStore({0}, settings: stored, saveFirst: true);
      final container = containerFor(store);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      await pumpEventQueue();

      expect(store.settings.theme, ThemePreference.light);
      expect(container.read(settingsProvider).themeMode, ThemeMode.light);
      expect(reported, hasLength(1));
    });

    test('a rebuild does not let an old failure undo a newer change', () async {
      final store = _FailingStore({0}, settings: stored);
      final container = containerFor(store);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      container.invalidate(settingsProvider);
      expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.system);
      await pumpEventQueue();

      expect(container.read(settingsProvider).themeMode, ThemeMode.system);
      expect(store.settings.theme, ThemePreference.system);
      expect(reported, hasLength(1));
    });

    test('a failure after dispose is only reported', () async {
      final store = _FailingStore({0}, settings: stored);
      final container = containerFor(store);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      container.dispose();
      await pumpEventQueue();

      expect(reported.single.exception, isA<StateError>());
    });

    test('an unreadable store is reported and keeps the state', () async {
      final store = _FailingStore({0}, settings: stored);
      final container = containerFor(store);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      store.unreadable = true;
      await pumpEventQueue();

      expect(container.read(settingsProvider).themeMode, ThemeMode.light);
      expect(reported, isNotEmpty);
    });

    test('a failed queueWrite from another caller changes no state', () async {
      final store = _FailingStore({0}, settings: stored);
      final container = containerFor(store);
      final notifier = container.read(settingsProvider.notifier);

      final write = notifier.queueWrite(
        (latest) => latest.copyWith(onboardingComplete: false),
      );
      notifier.setThemeMode(ThemeMode.light);
      await expectLater(write, throwsStateError);
      await pumpEventQueue();

      expect(container.read(settingsProvider).themeMode, ThemeMode.light);
      expect(store.settings.theme, ThemePreference.light);
      expect(reported, isEmpty);
    });
  });
}

/// Fails the settings writes whose 0-based position is in [failOn].
class _FailingStore extends InMemoryLocalStore {
  _FailingStore(this.failOn, {super.settings, this.saveFirst = false});

  final Set<int> failOn;

  /// Save the value and then throw, as a failed Hive compaction does.
  final bool saveFirst;
  bool unreadable = false;
  int _writes = 0;

  @override
  UserSettings readSettings() =>
      unreadable ? throw StateError('read failed') : super.readSettings();

  @override
  Future<void> writeSettings(UserSettings value) async {
    final fails = failOn.contains(_writes++);
    // Finish on a later event, so a rollback that runs too early or too late
    // cannot find the next write already saved.
    await Future<void>.delayed(Duration.zero);
    if (!fails || saveFirst) await super.writeSettings(value);
    if (fails) throw StateError('write failed');
  }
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
