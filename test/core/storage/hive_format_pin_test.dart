import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/storage/hive_adapters.dart';
import 'package:kindling/core/storage/hive_registry.dart';

// KIN-68: pins the persisted Hive format to literal values.
//
// Readers' saved progress lives in these boxes, under these type ids and this
// record key. Changing any value below orphans data that is already saved in
// readers' browsers: it stops loading, and nothing fails at runtime.
// Changing one requires a data migration, not just an edit to this test.
void main() {
  group('persisted Hive format', () {
    test('type ids are pinned', () {
      expect(HiveTypeIds.userStats, 0);
      expect(HiveTypeIds.userSettings, 1);
      expect(HiveTypeIds.bigStoryProgress, 2);
      expect(HiveTypeIds.disciplineProgress, 3);
      expect(HiveTypeIds.quizResults, 4);
      expect(HiveTypeIds.ledgerEntry, 5);
    });

    test('each adapter writes its pinned type id', () {
      expect(UserStatsAdapter().typeId, 0);
      expect(UserSettingsAdapter().typeId, 1);
      expect(BigStoryProgressAdapter().typeId, 2);
      expect(DisciplineProgressAdapter().typeId, 3);
      expect(QuizResultRecordAdapter().typeId, 4);
      expect(LedgerEntryAdapter().typeId, 5);
    });

    test('box names are pinned', () {
      expect(HiveBoxNames.stats, 'stats');
      expect(HiveBoxNames.settings, 'settings');
      expect(HiveBoxNames.bigStoryProgress, 'big_story_progress');
      expect(HiveBoxNames.disciplineProgress, 'discipline_progress');
      expect(HiveBoxNames.quizResults, 'quiz_results');
      expect(HiveBoxNames.ledger, 'ledger');
      expect(HiveBoxNames.sync, 'sync');
    });

    test('record key is pinned', () {
      expect(LocalStoreService.recordKey, 'current');
    });
  });
}
