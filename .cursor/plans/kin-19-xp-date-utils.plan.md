---
name: KIN-19 XPCalculator and DateUtils
overview: "Pure Dart utilities for XP awards/level tiers and Sabbath/grace date logic per technical_spec.md §5.2–5.5. Fill empty stubs in lib/core/utils/ with unit tests. No Hive/providers/UI."
todos:
  - id: task-1-date-utils
    content: "Task 1: Implement DateUtils + unit tests (Sabbath, missed days, streak eligibility)"
    status: pending
  - id: task-2-xp-calculator
    content: "Task 2: Implement XPCalculator + XpLevel + unit tests (awards, tiers, progress)"
    status: pending
isProject: false
---

# KIN-19 — XPCalculator & DateUtils

## Spec

Canonical: [docs/technical_spec.md](../../docs/technical_spec.md) **§5.2–5.5** (also §3 architecture paths). Jira: [KIN-19](https://informedcrew.atlassian.net/browse/KIN-19). Parent epic: KIN-1.

Existing empty stubs (overwrite; do not leave empty):

- `lib/core/utils/date_utils.dart`
- `lib/core/utils/xp_calculator.dart`

Existing type to reuse: `lib/core/models/sabbath_day.dart` (`SabbathDay` enum Sun–Sat).

## Global Constraints

- Pure Dart only — no Flutter widgets, no Firebase, no Hive, no Riverpod in these utils
- Prefer `const` constructors / static methods; snake_case files, PascalCase classes
- Do not invent alternate XP amounts or level thresholds — use Spec values below verbatim
- Do not wire providers or screens in this ticket
- Unit tests under `test/core/utils/`; run with `flutter test`
- commits: one logical commit per task (message references KIN-19)

### Spec values (binding)

**XP awards (§5.2–5.3):**

| Event | XP |
|-------|-----|
| Complete Big Story session | 50 |
| Perfect quiz (2/2) bonus | +25 |
| First story of the day bonus | +10 |
| Mark chapter as read | 30 |
| First read of the day bonus | +10 |

**Levels (§5.4):**

| Range (inclusive) | Name |
|-------------------|------|
| 0–499 | Seeker |
| 500–1,499 | Sojourner |
| 1,500–3,999 | Pilgrim |
| 4,000–9,999 | Disciple |
| 10,000+ | Servant |

**Streak / Sabbath / Grace (§5.4–5.5) — logic DateUtils must support:**

- A calendar day is local-timezone date (ignore clock time when comparing days)
- Sabbath: when `sabbathDay` is non-null and matches the date’s weekday, streak is preserved without activity; reading is still allowed
- `sabbathDay == null` means Sabbath Mode disabled (onboarding “No thanks”)
- Missed day = a non-Sabbath calendar day with no qualifying session
- Exactly one consecutive missed non-Sabbath day → Grace Reset eligible
- Two or more consecutive missed non-Sabbath days → streak must reset (providers call this later; utils expose the count / eligibility helpers)

**Weekday mapping:** Dart `DateTime.weekday` is Mon=1 … Sun=7. Map `SabbathDay` as:

| SabbathDay | DateTime.weekday |
|------------|------------------|
| monday | 1 |
| tuesday | 2 |
| wednesday | 3 |
| thursday | 4 |
| friday | 5 |
| saturday | 6 |
| sunday | 7 |

---

## Task 1: DateUtils + tests

**Files:**

- Create/overwrite: `lib/core/utils/date_utils.dart`
- Create: `test/core/utils/date_utils_test.dart`

**API (implement exactly these public members; private helpers OK):**

```dart
abstract final class DateUtils {
  /// Local calendar date at 00:00:00.000 for [date]'s year/month/day.
  static DateTime calendarDay(DateTime date);

  /// True when [date] falls on [sabbathDay]. False if [sabbathDay] is null.
  static bool isSabbath(DateTime date, SabbathDay? sabbathDay);

  /// Number of whole local calendar days from [from] to [to] (to - from).
  /// Uses calendarDay; negative if [to] is before [from].
  static int calendarDaysBetween(DateTime from, DateTime to);

  /// Count consecutive missed *non-Sabbath* days strictly after [lastActivityDay]
  /// up to (not including) [asOfDay], walking forward one calendar day at a time.
  /// Sabbath days in the gap do not increment the miss count.
  /// If [lastActivityDay] is on/after [asOfDay], return 0.
  static int consecutiveMissedNonSabbathDays({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  });

  /// True when exactly one consecutive missed non-Sabbath day exists in the gap
  /// (Grace Reset eligible per §5.4).
  static bool isGraceResetEligible({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  });

  /// True when streak must reset: two or more consecutive missed non-Sabbath days.
  static bool shouldResetStreak({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  });

  /// True when streak is preserved without requiring activity today:
  /// today is Sabbath, OR zero missed non-Sabbath days since last activity
  /// (i.e. last activity was yesterday or today, after skipping Sabbaths in between).
  /// Prefer deriving from consecutiveMissedNonSabbathDays == 0 OR isSabbath(asOfDay).
  static bool isStreakPreservedWithoutActivity({
    required DateTime lastActivityDay,
    required DateTime asOfDay,
    SabbathDay? sabbathDay,
  });
}
```

**Tests (required cases):**

1. `calendarDay` strips time
2. `isSabbath` true/false for each mapping; null sabbath → always false
3. Gap with only Sabbath between activity days → 0 missed
4. One non-Sabbath miss → grace eligible, not reset
5. Two non-Sabbath misses → reset, not grace eligible
6. Sabbath in the middle of a multi-day gap does not count toward miss count
7. `lastActivityDay` same as / after `asOfDay` → 0 missed

**Commit:** `Add DateUtils for Sabbath and grace streak math (KIN-19).`

---

## Task 2: XPCalculator + XpLevel + tests

**Files:**

- Create/overwrite: `lib/core/utils/xp_calculator.dart`
- Create: `test/core/utils/xp_calculator_test.dart`
- Optional shared enum in same file or `lib/core/models/xp_level.dart` — prefer `lib/core/models/xp_level.dart` for clarity

**API:**

```dart
enum XpLevel { seeker, sojourner, pilgrim, disciple, servant }

extension XpLevelLabel on XpLevel {
  String get displayName; // "Seeker", "Sojourner", ...
}

abstract final class XPCalculator {
  static const int storySessionXp = 50;
  static const int perfectQuizBonusXp = 25;
  static const int firstStoryOfDayBonusXp = 10;
  static const int chapterReadXp = 30;
  static const int firstReadOfDayBonusXp = 10;

  /// Big Story completion XP for one session.
  /// [quizScore] is 0–2 (correct answers). Perfect bonus only when quizScore == 2.
  static int storyCompletionXp({
    required int quizScore,
    required bool firstStoryOfDay,
  });

  /// Discipline chapter mark-as-read XP.
  static int chapterMarkReadXp({required bool firstReadOfDay});

  static XpLevel levelForTotalXp(int totalXp);

  /// XP threshold where [level] begins (Seeker=0, Sojourner=500, ... Servant=10000).
  static int minXpForLevel(XpLevel level);

  /// Exclusive upper bound of [level]'s range; null for Servant (open-ended).
  static int? maxXpExclusiveForLevel(XpLevel level);

  /// XP still needed to reach next level; 0 if already Servant.
  static int xpToNextLevel(int totalXp);

  /// Progress within current level toward next, in [0.0, 1.0].
  /// Servant returns 1.0.
  static double progressToNextLevel(int totalXp);
}
```

**Award formulas:**

- `storyCompletionXp` = 50 + (quizScore == 2 ? 25 : 0) + (firstStoryOfDay ? 10 : 0)
- `chapterMarkReadXp` = 30 + (firstReadOfDay ? 10 : 0)
- Clamp/assert quizScore into 0–2 (if out of range, treat as clamped 0–2)

**Tests (required):**

1. Story base / perfect / first-of-day / combined totals
2. Chapter base / first-of-day
3. Level boundaries: 0, 499, 500, 1499, 1500, 3999, 4000, 9999, 10000
4. `xpToNextLevel` / `progressToNextLevel` at mid-tier and at Servant
5. Display names match Spec strings

**Commit:** `Add XPCalculator and XpLevel tiers (KIN-19).`

---

## Out of scope

- StreakProvider / XPProvider (KIN-13/14)
- Hive persistence (KIN-17)
- UI / Lottie / notifications
- Firestore sync
