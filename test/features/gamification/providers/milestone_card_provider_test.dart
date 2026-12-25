import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/milestone_card_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';

import '../../../support/in_memory_local_store.dart';

/// Wednesday; the default Sabbath is Sunday.
final _wednesday = DateTime(2026, 11, 18, 12);

/// Last read the day before [_wednesday].
InMemoryLocalStore _storeAt(int streak, {String lastRead = '2026-11-17'}) =>
    InMemoryLocalStore(
      stats: UserStats(
        streakCount: streak,
        longestStreak: streak,
        lastReadDate: lastRead,
      ),
    );

void main() {
  late DateTime now;

  setUp(() => now = _wednesday);

  ProviderContainer newContainer(InMemoryLocalStore store) {
    final container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        streakClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Lets rebuilds and the card's deferred work finish.
  Future<void> settle() => pumpEventQueue();

  /// A container whose card is listened to from before any read.
  ProviderContainer listening(InMemoryLocalStore store) {
    final container = newContainer(store);
    container.listen(milestoneCardProvider, (_, _) {});
    return container;
  }

  Future<void> read(ProviderContainer container) async {
    await container.read(streakProvider.future);
    await container.read(streakProvider.notifier).recordReading();
    await settle();
  }

  for (final days in streakMilestones) {
    test('a read from ${days - 1} to $days shows $days', () async {
      final container = listening(_storeAt(days - 1));
      await settle();
      expect(container.read(milestoneCardProvider), isNull);

      await read(container);

      expect(container.read(milestoneCardProvider), days);
      // Taken from the one-shot signal, which is now spent.
      expect(
        container.read(streakProvider.notifier).consumeMilestone(),
        isNull,
      );
    });
  }

  test('a read that crosses nothing shows nothing', () async {
    final container = listening(_storeAt(7));
    await read(container);
    expect(container.read(milestoneCardProvider), isNull);
  });

  test('dismissed stays dismissed when the streak rebuilds', () async {
    final container = listening(_storeAt(6));
    await read(container);

    container.read(milestoneCardProvider.notifier).dismiss();
    container.invalidate(streakProvider);
    await settle();

    expect(container.read(milestoneCardProvider), isNull);
  });

  test('a rebuild of the streak keeps an open card', () async {
    final container = listening(_storeAt(6));
    await read(container);

    container.invalidate(streakProvider);
    await settle();

    expect(container.read(milestoneCardProvider), 7);
  });

  test('a relaunch at the milestone shows nothing', () async {
    final store = _storeAt(6);
    await read(listening(store));

    final relaunched = listening(store);
    await relaunched.read(streakProvider.future);
    await settle();

    expect(relaunched.read(milestoneCardProvider), isNull);
  });

  test('the next day\'s read clears it', () async {
    final container = listening(_storeAt(6));
    await read(container);

    now = DateTime(2026, 11, 19, 12);
    await read(container);

    expect(container.read(milestoneCardProvider), isNull);
  });

  test('a second read the same day keeps it', () async {
    final container = listening(_storeAt(6));
    await read(container);
    await read(container);
    expect(container.read(milestoneCardProvider), 7);
  });

  test('a listener added after the read still gets it', () async {
    final container = newContainer(_storeAt(6));
    await read(container);

    container.listen(milestoneCardProvider, (_, _) {});
    await settle();

    expect(container.read(milestoneCardProvider), 7);
  });

  test('a listener added after the streak has settled still gets it', () async {
    final container = newContainer(_storeAt(6));
    // The completion screen watches the streak before Home is ever opened.
    container.listen(streakProvider, (_, _) {});
    await read(container);

    container.listen(milestoneCardProvider, (_, _) {});
    await settle();

    expect(container.read(milestoneCardProvider), 7);
  });

  test('a milestone unseen until the streak moved on is dropped', () async {
    final container = newContainer(_storeAt(6));
    await read(container);
    now = DateTime(2026, 11, 19, 12);
    await read(container);

    container.listen(milestoneCardProvider, (_, _) {});
    await settle();

    expect(container.read(milestoneCardProvider), isNull);
  });

  test(
    'keeping the streak with Grace Reset across a milestone shows it',
    () async {
      // Monday was the last read, so only Tuesday was missed.
      final container = listening(_storeAt(6, lastRead: '2026-11-16'));
      await container.read(streakProvider.future);

      await container.read(streakProvider.notifier).invokeGraceReset();
      await read(container);

      expect(container.read(milestoneCardProvider), 7);
    },
  );
}
