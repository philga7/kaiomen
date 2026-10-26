# KIN-13 — StatsNotifier + StreakProvider (Sabbath / Grace Reset)

**Jira:** [KIN-13](https://informedcrew.atlassian.net/browse/KIN-13) (epic KIN-1). Approach: SDD.
**Spec:** `docs/technical_spec.md` §3 (AsyncNotifier for streak), §4 (stats model; conflict: higher streak/total_xp wins — sync later), §5.4–5.5. Phil's Oct 25, 2026 decisions (do not re-grill):

1. Device-only Hive for now; no-op sync seam for KIN-18; no Firestore writes before KIN-58.
2. Single stats-owner notifier; streak and XP write through it.
3. Grace Reset is user-invoked only when `isGraceResetEligible`; preserves streak, adds no day, increments `grace_resets_used`.
4. Reading on Sabbath increments streak; missed Sabbath only preserves.
5. Day boundary: device-local midnight via `DateUtils.calendarDay`; test DST spring/fall.
6. Provider exposes reached milestone (7/30/100/365); no animation (KIN-4).

KIN-14 (XPProvider) depends on Task 1's stats owner; do not implement XP here.

## Global constraints

- Hive-first; no UI path awaits Firestore; no Firebase calls from providers.
- Use existing `DateUtils` — no new date math.
- Use existing `LocalStoreService.readStats` / `writeStats` (Hive key `"current"`).
- Sabbath day comes from `LocalStoreService.readSettings().sabbathDay` (`null` = disabled).
- `last_read_date` is ISO calendar date `YYYY-MM-DD` (local calendar day).
- No widget changes; no hardcoded colors/strings in widgets.
- `flutter analyze --fatal-infos` clean; tests under `test/features/gamification/providers/`.
- Controller squashes SDD task commits into one `feat(KIN-13): …` before PR.

## Task 1: StatsNotifier — sole UserStats Hive owner + no-op sync seam

**Files:**
- Create `lib/features/gamification/providers/stats_provider.dart`
- Create `test/features/gamification/providers/stats_provider_test.dart`

**Behavior:**
- `StatsNotifier extends Notifier<UserStats>` (or `AsyncNotifier` only if load is async; prefer sync Hive read like `DisciplineNotifier`).
- `build()` reads `ref.watch(localStoreServiceProvider).readStats()`.
- Public API (names may be refined if clearer, but keep this surface):
  - `Future<void> save(UserStats next)` — writes Hive immediately, updates `state`, then calls protected/no-op `Future<void> syncStats(UserStats stats)` (empty body; comment `// KIN-18`).
  - `Future<void> update(UserStats Function(UserStats current) transform)` — `save(transform(state))`.
- Only this notifier writes streak/XP fields to Hive. No Firestore imports.
- Unit tests: empty Hive → default `UserStats`; `save` / `update` round-trip through Hive after close+reopen; `syncStats` is invocable and does not throw / does not call Firebase.

**Verify:** `flutter test test/features/gamification/providers/stats_provider_test.dart`

## Task 2: Streak models + StreakNotifier (AsyncNotifier) wired through stats

**Files:**
- Create `lib/features/gamification/providers/streak_provider.dart`
- Create `test/features/gamification/providers/streak_provider_test.dart` (start; expand in Task 3)

**Types:**
```dart
class StreakSnapshot {
  const StreakSnapshot({
    required this.streakCount,
    required this.longestStreak,
    required this.lastReadDate,
    required this.graceResetsUsed,
    required this.graceResetAvailable,
    this.reachedMilestone,
  });
  final int streakCount;
  final int longestStreak;
  final String? lastReadDate;
  final int graceResetsUsed;
  final bool graceResetAvailable; // DateUtils.isGraceResetEligible vs now + sabbath
  final int? reachedMilestone; // 7 | 30 | 100 | 365 or null
}
```

**Behavior:**
- `StreakNotifier extends AsyncNotifier<StreakSnapshot>`.
- `build()`: read stats from `statsProvider`; compute `graceResetAvailable` for `DateTime.now()` + settings sabbath; `reachedMilestone` from current streak (highest of 7/30/100/365 that `streakCount >= m`, or null if none); return `AsyncData`.
- Injectable clock for tests: optional `DateTime Function()? clock` override via provider, OR pass `DateTime now` into methods only and compute availability in methods/state after actions. Prefer a `streakClockProvider = Provider<DateTime Function()>((_) => DateTime.now)` overridden in tests.
- `Future<void> recordReading({DateTime? now})`:
  1. Resolve `now` (default clock), `today = DateUtils.calendarDay(now)`, `todayIso`.
  2. If `last_read_date == todayIso`: no-op (already counted).
  3. Load sabbath from settings.
  4. If `last_read_date == null`: set streak=1, longest=max, last=todayIso; save via stats; expose milestone if any.
  5. Else parse last day; if `DateUtils.shouldResetStreak(...)`: set streak to 0 then treat as fresh start → streak=1 for today.
  6. Else if `DateUtils.isGraceResetEligible(...)` and grace was **not** invoked: same as reset path (streak breaks → 1 for today). Do **not** auto-invoke grace.
  7. Else (0 missed non-Sabbath, including Sabbath-only gaps / consecutive day): streak += 1; update longest; last=todayIso. Sabbath **read** takes this path (+1).
  8. Persist only via `statsProvider.notifier.update/save`. Set `reachedMilestone` to the milestone value **newly crossed** this increment (if streak hits exactly 7/30/100/365, or crosses it — use: if new streak is in {7,30,100,365} expose that; if somehow jumping, expose highest m where old < m && new >= m).
- `Future<void> invokeGraceReset({DateTime? now})`:
  1. If not `isGraceResetEligible`: no-op (or throw — prefer no-op + leave state unchanged).
  2. Preserve `streakCount`; set `last_read_date` to ISO of calendar day **before** `asOf` (`DateUtils.calendarDay(now).subtract` via date-only: `DateTime(y, m, d - 1)`); increment `grace_resets_used`; do **not** add a streak day.
  3. Persist via stats notifier.
- After mutations, refresh `state` to a new `AsyncData(StreakSnapshot(...))` with updated `graceResetAvailable` / milestone.

**Verify:** smoke tests: first read → streak 1; consecutive day → +1.

## Task 3: Full streak unit matrix

**Files:** `test/features/gamification/providers/streak_provider_test.dart`

Cover (Hive + ProviderContainer overrides for store/clock/settings as needed):

| Case | Expect |
|------|--------|
| First read | streak 1, longest 1, last=today |
| Consecutive day | streak +1 |
| Sabbath read | streak +1 (sabbath configured to today) |
| Missed Sabbath only | before reading: streak preserved (`graceResetAvailable` false, not reset); then optional read +1 |
| One missed day, not invoked | `graceResetAvailable` true; `recordReading` → streak becomes 1 (broke) |
| One missed day, invoked | grace keeps streak; `grace_resets_used` +1; last bridged; then next `recordReading` can +1 |
| Two+ missed days | streak resets to 0 then today → 1; no guilt strings in provider |
| `longest_streak` | grows when current exceeds; survives a later reset |
| DST spring-forward boundary | consecutive calendar days across US spring DST still +1 (construct local `DateTime`s on either side of transition) |
| DST fall-back boundary | same for fall |
| `sabbath_day` disabled (`null`) | Sabbath helpers treat as no Sabbath; misses count normally |
| Milestone crossings | 7, 30, 100, 365 expose `reachedMilestone` |

Seed settings via `LocalStoreService.writeSettings` in tests (not the incomplete `settingsProvider`).

**Verify:** `flutter test test/features/gamification/providers/`

## Task 4: KIN-13 docs touch (ROADMAP status for this ticket only if committing alone)

Do **not** write the batch DECISIONS/ROADMAP sync here if the multi-ticket PR will land them in the same branch via the controller's final docs pass — leave a stub note. If this task runs last on the branch before PR: skip; controller owns ROADMAP/DECISIONS for the four-ticket PR.

**Verify:** n/a
