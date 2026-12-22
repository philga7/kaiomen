import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/utils/date_utils.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

void main() {
  late Directory tempDir;
  const store = LocalStoreService();

  ProviderContainer createContainer({DateTime Function()? clock}) {
    final container = ProviderContainer(
      overrides: [
        if (clock != null) streakClockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<StreakSnapshot> readStreak(ProviderContainer container) async {
    return container.read(streakProvider.future);
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('streak_provider_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('first read sets streak to 1', () async {
    final day = DateTime(2026, 4, 9, 10);
    final container = createContainer(clock: () => day);

    await container.read(streakProvider.notifier).recordReading();
    final snap = await readStreak(container);

    expect(snap.streakCount, 1);
    expect(snap.longestStreak, 1);
    expect(snap.lastReadDate, '2026-04-09');
    expect(store.readStats().streakCount, 1);
  });

  test('consecutive day increments streak', () async {
    await store.writeStats(
      const UserStats(
        streakCount: 2,
        longestStreak: 2,
        lastReadDate: '2026-04-08',
      ),
    );
    final container = createContainer(clock: () => DateTime(2026, 4, 9, 9));

    await container.read(streakProvider.notifier).recordReading();
    final snap = await readStreak(container);

    expect(snap.streakCount, 3);
    expect(snap.longestStreak, 3);
    expect(snap.lastReadDate, '2026-04-09');
  });

  test('same-day re-read is a no-op', () async {
    await store.writeStats(
      const UserStats(
        streakCount: 4,
        longestStreak: 4,
        lastReadDate: '2026-04-09',
      ),
    );
    final container = createContainer(clock: () => DateTime(2026, 4, 9, 20));

    await container.read(streakProvider.notifier).recordReading();
    final snap = await readStreak(container);

    expect(snap.streakCount, 4);
    expect(snap.lastReadDate, '2026-04-09');
  });

  // KIN-99: a lastReadDate a little after today (clock moved back, time zone
  // change) is treated like a same-day re-read: no streak change, no
  // milestone, and the stored stats stay as they are.
  //
  // KIN-158: that only holds up to two days ahead. Further
  // out is bad data (corrupt store, bad sync); the read clamps the date to
  // today and keeps the streak count, so the streak can't freeze.
  group('lastReadDate after today', () {
    final now = DateTime(2026, 4, 9, 9);

    Future<void> expectNoChange(String lastReadDate) async {
      final seeded = UserStats(
        streakCount: 6,
        longestStreak: 6,
        lastReadDate: lastReadDate,
      );
      await store.writeStats(seeded);
      final container = createContainer(clock: () => now);

      await container.read(streakProvider.notifier).recordReading();
      final snap = await readStreak(container);

      expect(snap.streakCount, 6);
      expect(snap.longestStreak, 6);
      expect(snap.lastReadDate, lastReadDate);
      expect(snap.reachedMilestone, isNull);
      expect(snap.newMilestone, isNull);
      expect(store.readStats().streakCount, 6);
      expect(store.readStats().lastReadDate, lastReadDate);
    }

    Future<ProviderContainer> expectClampedToToday(
      String lastReadDate, {
      int streak = 6,
      int? reachedMilestone,
    }) async {
      await store.writeStats(
        UserStats(
          streakCount: streak,
          longestStreak: streak,
          lastReadDate: lastReadDate,
        ),
      );
      final container = createContainer(clock: () => now);
      final notifier = container.read(streakProvider.notifier);

      await notifier.recordReading();
      final snap = await readStreak(container);

      expect(snap.streakCount, streak);
      expect(snap.longestStreak, streak);
      expect(snap.lastReadDate, '2026-04-09');
      expect(snap.reachedMilestone, reachedMilestone);
      expect(snap.newMilestone, isNull);
      expect(notifier.consumeMilestone(), isNull);
      expect(store.readStats().streakCount, streak);
      expect(store.readStats().lastReadDate, '2026-04-09');
      return container;
    }

    test('tomorrow leaves the streak and milestone alone', () async {
      await expectNoChange('2026-04-10');
    });

    test('a date at the bound leaves the streak and milestone alone', () async {
      await expectNoChange('2026-04-11');
    });

    test(
      'one day past the bound clamps to today and keeps the streak',
      () async {
        await expectClampedToToday('2026-04-12');
      },
    );

    // Before KIN-158 this case was ignored like tomorrow; 41 days ahead is
    // now past the bound, so it clamps.
    test('a later month clamps to today and keeps the streak', () async {
      await expectClampedToToday('2026-05-20');
    });

    test('a far-future date clamps to today and keeps the streak', () async {
      await expectClampedToToday('2099-01-01');
    });

    // 29 + 1 would cross 30; the clamp adds nothing, so 7 (already reached)
    // stays the highest and no celebration is queued.
    test('bad data one short of a milestone fires no milestone', () async {
      await expectClampedToToday('2099-01-01', streak: 29, reachedMilestone: 7);
    });

    test('the next day after a clamp continues the streak', () async {
      await expectClampedToToday('2099-01-01');
      final container = createContainer(clock: () => DateTime(2026, 4, 10, 9));

      await container.read(streakProvider.notifier).recordReading();
      final snap = await readStreak(container);

      expect(snap.streakCount, 7);
      expect(snap.lastReadDate, '2026-04-10');
    });
  });

  test('Sabbath read increments streak like any other day', () async {
    // 2026-04-12 is Sunday.
    await store.writeSettings(
      const UserSettings(sabbathDay: SabbathDay.sunday),
    );
    await store.writeStats(
      const UserStats(
        streakCount: 5,
        longestStreak: 5,
        lastReadDate: '2026-04-11',
      ),
    );
    final sunday = DateTime(2026, 4, 12, 11);
    expect(DateUtils.isSabbath(sunday, SabbathDay.sunday), isTrue);

    final container = createContainer(clock: () => sunday);
    await container.read(streakProvider.notifier).recordReading();
    final snap = await readStreak(container);

    expect(snap.streakCount, 6);
    expect(snap.lastReadDate, '2026-04-12');
  });

  test('missed Sabbath only preserves streak without Grace Reset', () async {
    // Last read Saturday 4/11; asOf Monday 4/13; Sunday Sabbath → 0 non-Sabbath misses.
    await store.writeSettings(
      const UserSettings(sabbathDay: SabbathDay.sunday),
    );
    await store.writeStats(
      const UserStats(
        streakCount: 10,
        longestStreak: 10,
        lastReadDate: '2026-04-11',
      ),
    );
    final monday = DateTime(2026, 4, 13, 8);
    final container = createContainer(clock: () => monday);

    final before = await readStreak(container);
    expect(before.streakCount, 10);
    expect(before.graceResetAvailable, isFalse);

    await container.read(streakProvider.notifier).recordReading();
    final after = await readStreak(container);
    expect(after.streakCount, 11);
  });

  test(
    'one missed day: eligible; without invoke, reading resets to 1',
    () async {
      await store.writeSettings(
        const UserSettings(sabbathDay: SabbathDay.sunday),
      );
      await store.writeStats(
        const UserStats(
          streakCount: 8,
          longestStreak: 8,
          lastReadDate: '2026-04-07',
        ),
      );
      // Wed 4/8 missed; asOf Thu 4/9 → one miss (Sabbath Sunday not in gap).
      final asOf = DateTime(2026, 4, 9, 10);
      final container = createContainer(clock: () => asOf);

      final before = await readStreak(container);
      expect(before.graceResetAvailable, isTrue);

      await container.read(streakProvider.notifier).recordReading();
      final after = await readStreak(container);

      expect(after.streakCount, 1);
      expect(after.longestStreak, 8);
      expect(after.graceResetsUsed, 0);
    },
  );

  test(
    'one missed day: invoke Grace Reset preserves streak and adds no day',
    () async {
      await store.writeStats(
        const UserStats(
          streakCount: 8,
          longestStreak: 8,
          lastReadDate: '2026-04-07',
          graceResetsUsed: 2,
        ),
      );
      final asOf = DateTime(2026, 4, 9, 10);
      final container = createContainer(clock: () => asOf);

      await container.read(streakProvider.notifier).invokeGraceReset();
      final afterGrace = await readStreak(container);

      expect(afterGrace.streakCount, 8);
      expect(afterGrace.graceResetsUsed, 3);
      expect(afterGrace.lastReadDate, '2026-04-08');
      expect(afterGrace.graceResetAvailable, isFalse);

      await container.read(streakProvider.notifier).recordReading();
      final afterRead = await readStreak(container);
      expect(afterRead.streakCount, 9);
    },
  );

  test('held milestone clears when streak no longer qualifies', () async {
    await store.writeStats(
      const UserStats(
        streakCount: 6,
        longestStreak: 6,
        lastReadDate: '2026-04-07',
      ),
    );
    final container = createContainer(clock: () => DateTime(2026, 4, 8, 10));

    await container.read(streakProvider.notifier).recordReading();
    expect((await readStreak(container)).reachedMilestone, 7);

    await container
        .read(statsProvider.notifier)
        .save(
          const UserStats(
            streakCount: 3,
            longestStreak: 7,
            lastReadDate: '2026-04-08',
          ),
        );
    final afterDrop = await readStreak(container);
    expect(afterDrop.streakCount, 3);
    expect(afterDrop.reachedMilestone, isNull);
  });

  // KIN-100: newMilestone is a one-shot signal for the celebration.
  group('newMilestone one-shot', () {
    Future<ProviderContainer> crossSeven() async {
      await store.writeStats(
        const UserStats(
          streakCount: 6,
          longestStreak: 6,
          lastReadDate: '2026-04-07',
        ),
      );
      final container = createContainer(clock: () => DateTime(2026, 4, 8, 10));
      await container.read(streakProvider.notifier).recordReading();
      return container;
    }

    Future<void> rebuild(ProviderContainer container) async {
      final stats = container.read(statsProvider);
      await container.read(statsProvider.notifier).save(stats);
    }

    test('a crossing read sets newMilestone', () async {
      final container = await crossSeven();

      final snap = await readStreak(container);
      expect(snap.newMilestone, 7);
      expect(snap.reachedMilestone, 7);
    });

    test('consumeMilestone returns the milestone once', () async {
      final container = await crossSeven();
      final notifier = container.read(streakProvider.notifier);

      expect(notifier.consumeMilestone(), 7);
      expect(notifier.consumeMilestone(), isNull);
      expect((await readStreak(container)).newMilestone, isNull);
    });

    test('a rebuild after consume does not bring it back', () async {
      final container = await crossSeven();
      container.read(streakProvider.notifier).consumeMilestone();

      await rebuild(container);
      final snap = await readStreak(container);
      expect(snap.newMilestone, isNull);
      expect(snap.reachedMilestone, 7);
    });

    test('a rebuild before consume keeps it', () async {
      final container = await crossSeven();

      await rebuild(container);
      expect((await readStreak(container)).newMilestone, 7);
    });

    test('a relaunch starts with none', () async {
      await crossSeven();
      final relaunched = createContainer(clock: () => DateTime(2026, 4, 8, 11));

      final snap = await readStreak(relaunched);
      expect(snap.streakCount, 7);
      expect(snap.reachedMilestone, 7);
      expect(snap.newMilestone, isNull);
    });

    test('a later read that crosses none does not set it', () async {
      final container = await crossSeven();
      final notifier = container.read(streakProvider.notifier);
      notifier.consumeMilestone();

      await notifier.recordReading(now: DateTime(2026, 4, 9, 10));
      final snap = await readStreak(container);
      expect(snap.streakCount, 8);
      expect(snap.newMilestone, isNull);
    });

    test('a read that resets the streak drops it right away', () async {
      final container = await crossSeven();
      final notifier = container.read(streakProvider.notifier);

      // Two missed days, then a read: the streak restarts at 1. Consume
      // before the rebuild that the stats write schedules.
      await notifier.recordReading(now: DateTime(2026, 4, 11, 10));
      expect(notifier.consumeMilestone(), isNull);
      final snap = await readStreak(container);
      expect(snap.streakCount, 1);
      expect(snap.newMilestone, isNull);
    });

    test('it is dropped when the streak falls below it', () async {
      final container = await crossSeven();

      await container
          .read(statsProvider.notifier)
          .save(
            const UserStats(
              streakCount: 3,
              longestStreak: 7,
              lastReadDate: '2026-04-08',
            ),
          );
      expect((await readStreak(container)).newMilestone, isNull);
      expect(
        container.read(streakProvider.notifier).consumeMilestone(),
        isNull,
      );
    });
  });

  test(
    'two or more missed days resets streak to 1 with no guilt copy',
    () async {
      await store.writeStats(
        const UserStats(
          streakCount: 12,
          longestStreak: 20,
          lastReadDate: '2026-04-05',
        ),
      );
      // Missed 4/6 and 4/7; asOf 4/8.
      final container = createContainer(clock: () => DateTime(2026, 4, 8));

      await container.read(streakProvider.notifier).recordReading();
      final snap = await readStreak(container);

      expect(snap.streakCount, 1);
      expect(snap.longestStreak, 20);
      expect(snap.graceResetAvailable, isFalse);
    },
  );

  test('longest_streak tracks the peak across a later reset', () async {
    await store.writeStats(
      const UserStats(
        streakCount: 15,
        longestStreak: 15,
        lastReadDate: '2026-03-01',
      ),
    );
    final container = createContainer(clock: () => DateTime(2026, 3, 10));

    await container.read(streakProvider.notifier).recordReading();
    final snap = await readStreak(container);

    expect(snap.streakCount, 1);
    expect(snap.longestStreak, 15);
  });

  test(
    'DST spring-forward: consecutive calendar days still increment',
    () async {
      // US 2026 spring forward: 2026-03-08. Last activity 3/7, read on 3/8.
      await store.writeStats(
        const UserStats(
          streakCount: 3,
          longestStreak: 3,
          lastReadDate: '2026-03-07',
        ),
      );
      final container = createContainer(clock: () => DateTime(2026, 3, 8, 10));

      await container.read(streakProvider.notifier).recordReading();
      final snap = await readStreak(container);

      expect(snap.streakCount, 4);
      expect(
        DateUtils.calendarDaysBetween(
          DateTime(2026, 3, 7),
          DateTime(2026, 3, 8),
        ),
        1,
      );
    },
  );

  test('DST fall-back: consecutive calendar days still increment', () async {
    // US 2026 fall back: 2026-11-01. Last 10/31, read 11/1.
    await store.writeStats(
      const UserStats(
        streakCount: 3,
        longestStreak: 3,
        lastReadDate: '2026-10-31',
      ),
    );
    final container = createContainer(clock: () => DateTime(2026, 11, 1, 10));

    await container.read(streakProvider.notifier).recordReading();
    final snap = await readStreak(container);

    expect(snap.streakCount, 4);
  });

  test('sabbath_day disabled counts every missed day', () async {
    await store.writeSettings(const UserSettings(sabbathDay: null));
    await store.writeStats(
      const UserStats(
        streakCount: 5,
        longestStreak: 5,
        lastReadDate: '2026-04-10', // Friday
      ),
    );
    // Sunday 4/12 with sabbath disabled → missed Saturday → grace eligible.
    final container = createContainer(clock: () => DateTime(2026, 4, 12));

    final before = await readStreak(container);
    expect(before.graceResetAvailable, isTrue);

    await container.read(streakProvider.notifier).recordReading();
    expect((await readStreak(container)).streakCount, 1);
  });

  test('milestone crossings expose 7, 30, 100, and 365', () async {
    Future<int?> crossFrom(int streak, String lastIso, DateTime nextDay) async {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
      tempDir = await Directory.systemTemp.createTemp('streak_milestone');
      Hive.init(tempDir.path);
      await LocalStoreService.init();

      await store.writeStats(
        UserStats(
          streakCount: streak,
          longestStreak: streak,
          lastReadDate: lastIso,
        ),
      );
      final container = createContainer(clock: () => nextDay);
      await container.read(streakProvider.notifier).recordReading();
      return (await readStreak(container)).reachedMilestone;
    }

    expect(await crossFrom(6, '2026-01-01', DateTime(2026, 1, 2)), 7);
    expect(await crossFrom(29, '2026-01-01', DateTime(2026, 1, 2)), 30);
    expect(await crossFrom(99, '2026-01-01', DateTime(2026, 1, 2)), 100);
    expect(await crossFrom(364, '2026-01-01', DateTime(2026, 1, 2)), 365);
  });

  group('follows the Sabbath setting without a reload', () {
    // Last read Tue 4/7; asOf Thu 4/9. Wed 4/8 was missed.
    // Sunday Sabbath: Wed counts, so Grace Reset is available.
    // Wednesday Sabbath, or no rest day change the answer as shown below.
    const stats = UserStats(
      streakCount: 8,
      longestStreak: 8,
      lastReadDate: '2026-04-07',
    );
    final asOf = DateTime(2026, 4, 9, 10);

    Future<ProviderContainer> seeded({SabbathDay? day}) async {
      await store.writeSettings(UserSettings(sabbathDay: day));
      await store.writeStats(stats);
      return createContainer(clock: () => asOf);
    }

    test(
      'graceResetAvailable reflects a changed day, including null',
      () async {
        final container = await seeded(day: SabbathDay.sunday);
        expect((await readStreak(container)).graceResetAvailable, isTrue);

        container
            .read(settingsProvider.notifier)
            .setSabbathDay(SabbathDay.wednesday);
        expect((await readStreak(container)).graceResetAvailable, isFalse);

        container.read(settingsProvider.notifier).setSabbathDay(null);
        expect((await readStreak(container)).graceResetAvailable, isTrue);

        container
            .read(settingsProvider.notifier)
            .setSabbathDay(SabbathDay.wednesday);
        expect((await readStreak(container)).graceResetAvailable, isFalse);
        await pumpEventQueue(); // let the queued writes finish
      },
    );

    test('a day that could not be saved stops counting', () async {
      final reported = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = original);

      await store.writeSettings(
        const UserSettings(sabbathDay: SabbathDay.sunday),
      );
      await store.writeStats(stats);
      final container = ProviderContainer(
        overrides: [
          localStoreServiceProvider.overrideWithValue(
            const _FailingSettingsStore(),
          ),
          streakClockProvider.overrideWithValue(() => asOf),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(settingsProvider.notifier)
          .setSabbathDay(SabbathDay.wednesday);
      expect((await readStreak(container)).graceResetAvailable, isFalse);
      await pumpEventQueue();

      expect(reported, hasLength(1));
      expect((await readStreak(container)).graceResetAvailable, isTrue);
    });

    test('recordReading uses the new day', () async {
      final container = await seeded(day: SabbathDay.sunday);
      await readStreak(container);
      // Wed is now the rest day: no non-Sabbath miss, streak continues.
      container
          .read(settingsProvider.notifier)
          .setSabbathDay(SabbathDay.wednesday);

      await container.read(streakProvider.notifier).recordReading();
      expect((await readStreak(container)).streakCount, 9);
    });

    test('invokeGraceReset uses the new day', () async {
      final container = await seeded(day: SabbathDay.wednesday);
      await readStreak(container);
      container.read(settingsProvider.notifier).setSabbathDay(null);

      await container.read(streakProvider.notifier).invokeGraceReset();
      final snap = await readStreak(container);
      expect(snap.graceResetsUsed, 1);
      expect(snap.lastReadDate, '2026-04-08');
    });

    test('a settings change keeps the held milestone', () async {
      await store.writeSettings(
        const UserSettings(sabbathDay: SabbathDay.sunday),
      );
      await store.writeStats(
        const UserStats(
          streakCount: 6,
          longestStreak: 6,
          lastReadDate: '2026-04-07',
        ),
      );
      final container = createContainer(clock: () => DateTime(2026, 4, 8, 10));
      await container.read(streakProvider.notifier).recordReading();
      expect((await readStreak(container)).reachedMilestone, 7);

      container
          .read(settingsProvider.notifier)
          .setSabbathDay(SabbathDay.friday);
      final snap = await readStreak(container);
      expect(snap.streakCount, 7);
      expect(snap.reachedMilestone, 7);
    });

    test('the day rollover still refreshes after a settings rebuild', () async {
      await store.writeSettings(
        const UserSettings(sabbathDay: SabbathDay.sunday),
      );
      await store.writeStats(stats);
      var now = DateTime(2026, 4, 8, 23, 59, 59);
      final container = createContainer(clock: () => now);
      final sub = container.listen(streakProvider, (_, _) {});
      addTearDown(sub.close);
      // Wed 4/8: last read Tue 4/7, nothing missed yet.
      expect((await readStreak(container)).graceResetAvailable, isFalse);

      container
          .read(settingsProvider.notifier)
          .setSabbathDay(SabbathDay.friday);
      await readStreak(container);

      now = DateTime(2026, 4, 9, 0, 0, 1);
      await Future<void>.delayed(const Duration(seconds: 2));
      expect((await readStreak(container)).graceResetAvailable, isTrue);
    });
  });
}

class _FailingSettingsStore extends LocalStoreService {
  const _FailingSettingsStore();

  @override
  Future<void> writeSettings(UserSettings settings) async =>
      throw StateError('write failed');
}
