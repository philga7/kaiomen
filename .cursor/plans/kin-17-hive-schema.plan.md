# KIN-17 — Hive local schema & adapters

**Jira:** KIN-17 (parent epic KIN-1, Phase 1 foundation)
**Spec:** `docs/technical_spec.md` §4 "Data Model (Firestore + Hive)" — binding authority.
**Branch:** `feat/kin-17-hive-schema`

## Goal

Give the app an offline-first local store that mirrors the Firestore user documents
(`stats`, `settings`, `big_story_progress`, `discipline_progress`) so later tickets
(DisciplineProvider KIN-16, settings/gamification providers, Firestore sync KIN-56/57)
can read Hive first and write Hive immediately.

## Out of scope

- Riverpod state providers for stats/settings/progress (other KIN-1 children)
- Wiring `SettingsNotifier` / `ChapterReaderNotifier` to Hive
- Firestore sync, conflict resolution, auth, `profile` document
- Any UI change

## Global Constraints

- Field names in every `toMap()` / `fromMap()` are the spec §4 snake_case keys, verbatim:
  - stats: `streak_count` int, `longest_streak` int, `total_xp` int, `last_read_date` String ISO `"2026-04-09"` (nullable — never read), `grace_resets_used` int
  - settings: `sabbath_day` int (0=Sunday … 6=Saturday; -1 = disabled), `notification_enabled` bool, `notification_time` String `"07:00"`, `theme` `"system"|"light"|"dark"`, `notification_tone` `"gentle"|"standard"`
  - big_story_progress: `current_story_index` int (0-based; 0 = not started), `completed_stories` List<int>, `quiz_scores` Map<int,int> (score 0–2)
  - discipline_progress: `active_plan` `"canonical"|"chronological"`, `current_book` String, `current_chapter` int, `completed_chapters` List<String> like `["Mark_1"]`
- `toMap()` output must be Firestore-safe: `quiz_scores` is written with **String** keys (`{"3": 2}`); `fromMap()` accepts int or String keys.
- `fromMap()` never throws on a missing key or unknown enum string — it falls back to the field default (schema evolution).
- Models are plain Dart (no Flutter imports), immutable, `const` constructors with defaults, `copyWith`.
- Hand-written Hive `TypeAdapter`s — **no** `hive_generator` / no new pubspec dependencies.
- Hive type ids: UserStats `0`, UserSettings `1`, BigStoryProgress `2`, DisciplineProgress `3`.
- Box names: `stats`, `settings`, `big_story_progress`, `discipline_progress`; each holds one record under key `current`.
- Hive access only through `lib/core/services/local_store_service.dart`.
- Colors/strings rules don't apply (no UI). Follow Dart style; files snake_case.
- Verification: `flutter analyze` clean for touched files; focused `flutter test test/core/ test/features/` (full `flutter test` may fail on the iOS ephemeral read-only FS issue — not this ticket's concern).

## Task 1: Local data models + SabbathDay storage codec

**Files**

- Modify `lib/core/models/sabbath_day.dart` — add storage codec (top-level, below the enum):
  ```dart
  const int sabbathDisabledStorageValue = -1;

  /// 0 = Sunday … 6 = Saturday; null (disabled) -> -1.
  int sabbathDayToStorage(SabbathDay? day) => day?.index ?? sabbathDisabledStorageValue;

  /// Out-of-range values (including -1) -> null (disabled).
  SabbathDay? sabbathDayFromStorage(int value) =>
      value >= 0 && value < SabbathDay.values.length ? SabbathDay.values[value] : null;
  ```
  The enum order is already sunday…saturday, so `index` matches the spec. Do not reorder.
- Create `lib/features/gamification/models/user_stats.dart` — `class UserStats`
  - fields: `streakCount` (0), `longestStreak` (0), `totalXp` (0), `lastReadDate` (`String?`, null), `graceResetsUsed` (0)
- Create `lib/features/settings/models/user_settings.dart`
  - `enum ThemePreference { system, light, dark }`
  - `enum NotificationTone { gentle, standard }`
  - `class UserSettings` fields: `sabbathDay` (`SabbathDay?`, default `SabbathDay.sunday`), `notificationEnabled` (true), `notificationTime` (`String`, `'07:00'`), `theme` (`ThemePreference.system`), `notificationTone` (`NotificationTone.gentle`)
  - map encoding: `sabbath_day` via `sabbathDayToStorage` / `sabbathDayFromStorage`; enums via `.name`. A missing `sabbath_day` key → default Sunday; an explicit `-1` → null (disabled).
  - `copyWith` must be able to set `sabbathDay` to null: use a `bool clearSabbathDay = false` parameter.
- Create `lib/features/big_story/models/big_story_progress.dart` — `class BigStoryProgress`
  - fields: `currentStoryIndex` (0), `completedStories` (`List<int>`, `const []`), `quizScores` (`Map<int, int>`, `const {}`)
- Create `lib/features/discipline/models/discipline_progress.dart`
  - `enum DisciplinePlan { canonical, chronological }` (not `ReadingPlan` — that name is taken in `settings_provider.dart`)
  - `class DisciplineProgress` fields: `activePlan` (`DisciplinePlan.canonical`), `currentBook` (`'Genesis'`), `currentChapter` (1), `completedChapters` (`List<String>`, `const []`)
  - `static String chapterKey(String book, int chapter) => '${book}_$chapter';` (e.g. `chapterKey('Mark', 1) == 'Mark_1'`)

**Every model**

- `const` constructor with the defaults above
- `Map<String, dynamic> toMap()` with the Global Constraints keys
- `factory X.fromMap(Map<String, dynamic> map)` — tolerant: numbers via `(map[k] as num?)?.toInt()`, nested collections typed as plain `List` / `Map` (Hive returns `Map<dynamic, dynamic>`), unknown enum name → default, missing key → default
- `copyWith`
- Lists/maps returned from `fromMap` are unmodifiable (`List.unmodifiable` / `Map.unmodifiable`)
- No `==` / `hashCode` overrides (tests compare `toMap()` output)

**Tests** (`test/` mirrors `lib/`)

- `test/core/models/sabbath_day_test.dart`: Sunday→0, Saturday→6, null→-1; 0→Sunday, 6→Saturday, -1→null, 7→null; every enum value round-trips.
- One test file per model (`test/features/<feature>/models/<model>_test.dart`):
  - defaults: `const X().toMap()` equals the exact expected map literal
  - round-trip: a fully non-default instance → `toMap()` → `fromMap()` → `toMap()` equals the first map
  - `fromMap({})` yields defaults
  - settings: `sabbath_day: -1` → `sabbathDay == null` and `toMap()['sabbath_day'] == -1`; unknown `theme: 'neon'` → system; `copyWith(clearSabbathDay: true)` → null
  - big story: `toMap()['quiz_scores']` has String keys; `fromMap` accepts `{'quiz_scores': {3: 2}}` and `{'quiz_scores': {'3': 2}}` alike → `{3: 2}`
  - discipline: `chapterKey('Mark', 1) == 'Mark_1'`; unknown `active_plan` → canonical

**Verify:** `flutter test test/core/models/ test/features/` and `flutter analyze`.

## Task 2: Hive adapters, box registry, LocalStoreService, app init

Depends on Task 1 models.

**Files**

- Create `lib/core/storage/hive_registry.dart`
  ```dart
  abstract final class HiveTypeIds {
    static const int userStats = 0;
    static const int userSettings = 1;
    static const int bigStoryProgress = 2;
    static const int disciplineProgress = 3;
  }

  abstract final class HiveBoxNames {
    static const String stats = 'stats';
    static const String settings = 'settings';
    static const String bigStoryProgress = 'big_story_progress';
    static const String disciplineProgress = 'discipline_progress';
  }

  /// Idempotent — safe to call more than once (tests, hot restart).
  void registerHiveAdapters() { /* register each adapter if !Hive.isAdapterRegistered(id) */ }
  ```
- Create `lib/core/storage/hive_adapters.dart` — `UserStatsAdapter`, `UserSettingsAdapter`, `BigStoryProgressAdapter`, `DisciplineProgressAdapter`, each `extends TypeAdapter<T>`:
  - `typeId` from `HiveTypeIds`
  - `write`: `writer.writeMap(obj.toMap())`
  - `read`: `T.fromMap(Map<String, dynamic>.from(reader.readMap()))`
  (Storing the map rather than positional fields keeps the schema evolvable without migrations.)
- Create `lib/core/services/local_store_service.dart`
  ```dart
  class LocalStoreService {
    const LocalStoreService();
    static const String recordKey = 'current';

    /// Call after Hive.initFlutter() (app) or Hive.init(path) (tests).
    static Future<void> init() async { registerHiveAdapters(); /* open the 4 typed boxes */ }

    UserStats readStats();                       // box.get(recordKey) ?? const UserStats()
    Future<void> writeStats(UserStats stats);
    UserSettings readSettings();
    Future<void> writeSettings(UserSettings settings);
    BigStoryProgress readBigStoryProgress();
    Future<void> writeBigStoryProgress(BigStoryProgress progress);
    DisciplineProgress readDisciplineProgress();
    Future<void> writeDisciplineProgress(DisciplineProgress progress);
  }

  final localStoreServiceProvider = Provider<LocalStoreService>((ref) => const LocalStoreService());
  ```
  Reads are synchronous (boxes already open) so UI can render Hive data immediately.
  Use `Provider` from `flutter_riverpod`.
- Modify `lib/main.dart`: after `await Hive.initFlutter();` add `await LocalStoreService.init();`. No other main changes.

**Tests**

- `test/core/storage/hive_adapters_test.dart`: with `Hive.init(<temp dir>)` + `registerHiveAdapters()`, put each non-default model in a box, close + reopen the box, `get` returns an equal `toMap()`; `quiz_scores` int keys and `sabbath_day` disabled (null) survive; calling `registerHiveAdapters()` twice does not throw.
- `test/core/services/local_store_service_test.dart`: after `LocalStoreService.init()` on a temp dir, each `readX()` returns defaults when empty; `writeX` then `readX` returns the written value; after `Hive.close()` + `LocalStoreService.init()` again the values persist.
- `tearDown`: `await Hive.deleteFromDisk()` (or close + delete temp dir) so tests are isolated.

**Verify:** `flutter test test/core/ test/features/` and `flutter analyze`.
