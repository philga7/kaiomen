import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/models/xp_level.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/utils/xp_calculator.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';
import 'package:kindling/features/gamification/providers/xp_provider.dart';

void main() {
  late Directory tempDir;
  const store = LocalStoreService();

  ProviderContainer createContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('xp_provider_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  Future<void> seedXp(int totalXp) async {
    await store.writeStats(UserStats(totalXp: totalXp));
  }

  group('tier boundaries', () {
    final cases = <(int xp, XpLevel level, int toNext, double progress)>[
      (0, XpLevel.seeker, 500, 0.0),
      (499, XpLevel.seeker, 1, 499 / 500),
      (500, XpLevel.sojourner, 1000, 0.0),
      (1499, XpLevel.sojourner, 1, 999 / 1000),
      (1500, XpLevel.pilgrim, 2500, 0.0),
      (3999, XpLevel.pilgrim, 1, 2499 / 2500),
      (4000, XpLevel.disciple, 6000, 0.0),
      (9999, XpLevel.disciple, 1, 5999 / 6000),
      (10000, XpLevel.servant, 0, 1.0),
    ];

    for (final (xp, level, toNext, progress) in cases) {
      test('totalXp $xp → $level, xpToNext=$toNext', () async {
        await seedXp(xp);
        final state = createContainer().read(xpProvider);

        expect(state.totalXp, xp);
        expect(state.level, level);
        expect(state.xpToNextLevel, toNext);
        expect(state.progressToNextLevel, closeTo(progress, 1e-9));
        expect(state.level, XPCalculator.levelForTotalXp(xp));
        expect(state.xpToNextLevel, XPCalculator.xpToNextLevel(xp));
      });
    }
  });

  test('negative totalXp is treated as 0 (Seeker)', () async {
    await seedXp(-10);
    final state = createContainer().read(xpProvider);

    expect(state.level, XpLevel.seeker);
    expect(state.xpToNextLevel, 500);
    expect(state.progressToNextLevel, 0.0);
  });

  test('Servant progress is 1.0', () async {
    await seedXp(10000);
    expect(createContainer().read(xpProvider).progressToNextLevel, 1.0);

    await seedXp(25000);
    // Need fresh Hive write then new container after overwrite.
    await store.writeStats(const UserStats(totalXp: 25000));
    expect(createContainer().read(xpProvider).progressToNextLevel, 1.0);
  });

  test('awardXp writes through the stats notifier', () async {
    await seedXp(100);
    final container = createContainer();

    await container.read(xpProvider.notifier).awardXp(50);

    expect(container.read(xpProvider).totalXp, 150);
    expect(store.readStats().totalXp, 150);
    expect(container.read(statsProvider).totalXp, 150);
  });

  test('awardXp ignores non-positive amounts', () async {
    await seedXp(100);
    final container = createContainer();

    await container.read(xpProvider.notifier).awardXp(0);
    await container.read(xpProvider.notifier).awardXp(-5);

    expect(container.read(xpProvider).totalXp, 100);
  });
}
