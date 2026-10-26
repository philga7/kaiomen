import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';

void main() {
  late Directory tempDir;
  const store = LocalStoreService();

  ProviderContainer createContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('stats_provider_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('reads default UserStats when Hive is empty', () {
    final stats = createContainer().read(statsProvider);

    expect(stats.toMap(), const UserStats().toMap());
  });

  test('save writes Hive immediately and updates state', () async {
    final container = createContainer();
    const next = UserStats(
      streakCount: 3,
      longestStreak: 5,
      totalXp: 120,
      lastReadDate: '2026-04-09',
      graceResetsUsed: 1,
    );

    await container.read(statsProvider.notifier).save(next);

    expect(container.read(statsProvider).toMap(), next.toMap());
    expect(store.readStats().toMap(), next.toMap());
  });

  test('update transform persists across Hive close and reopen', () async {
    final container = createContainer();

    await container.read(statsProvider.notifier).update(
          (current) => current.copyWith(totalXp: current.totalXp + 50),
        );

    await Hive.close();
    await LocalStoreService.init();

    final reopened = createContainer().read(statsProvider);
    expect(reopened.totalXp, 50);
  });

  test('syncStats no-op seam completes without throwing', () async {
    final container = createContainer();
    const stats = UserStats(streakCount: 1);

    await expectLater(
      container.read(statsProvider.notifier).syncStats(stats),
      completes,
    );
  });
}
