@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';

void main() {
  const store = LocalStoreService();

  const stats = UserStats(
    streakCount: 3,
    longestStreak: 7,
    totalXp: 240,
    lastReadDate: '2026-10-23',
  );

  setUp(() async {
    await Hive.initFlutter();
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.close();
  });

  test('Hive.initFlutter and LocalStoreService write/read stats', () async {
    expect(store.readStats().toMap(), const UserStats().toMap());

    await store.writeStats(stats);

    expect(store.readStats().toMap(), stats.toMap());
  });

  test('written stats persist across Hive close and re-init', () async {
    await store.writeStats(stats);
    await Hive.close();

    await Hive.initFlutter();
    await LocalStoreService.init();

    expect(store.readStats().toMap(), stats.toMap());
  });
}
