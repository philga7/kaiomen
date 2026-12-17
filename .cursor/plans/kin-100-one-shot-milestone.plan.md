# KIN-100 — one-shot consume of a newly crossed streak milestone

## Why SDD

The ticket has no Approach line. It adds public API (a snapshot field and a notifier method), so the CLAUDE.md rule calls for SDD with a plan, not `/tdd`. It is still one seam: `lib/features/gamification/providers/streak_provider.dart` and its test.

## Problem

`StreakSnapshot.reachedMilestone` is the milestone crossed by the last `recordReading`, or on rebuild the highest milestone the streak has reached. A celebration that watches it fires again on every rebuild and every launch.

## Shape

- `StreakSnapshot.newMilestone` (`int?`): a milestone crossed by a read in this session that has not been consumed yet. It is null after a rebuild that follows a consume, and null on a fresh launch.
- `StreakNotifier.consumeMilestone()` returns that milestone once and clears it. A second call returns null.
- `reachedMilestone` keeps its current meaning, so nothing that reads it changes.

## Rules

1. `recordReading` sets the pending milestone only when the read crosses one (`_milestoneCrossed`). A read that crosses none leaves an unconsumed one in place.
2. A rebuild before consume keeps `newMilestone`, so the UI can't miss it.
3. The pending milestone is dropped when the streak falls below it, the same rule as the held `reachedMilestone`.
4. It lives in memory only. A relaunch starts with none, so a celebration never replays.

## Tasks

1. Tests in `test/features/gamification/providers/streak_provider_test.dart`: cross → `newMilestone` 7; consume returns 7 once, then null; a rebuild after consume stays null while `reachedMilestone` is still 7; a rebuild before consume keeps 7; a relaunch has none; a later read that crosses none doesn't bring it back.
2. Add the field, `copyWith` support, the pending state, and `consumeMilestone()`.
3. What's New: **No user-visible change** (no UI reads it yet).

## Out of scope

The celebration UI itself, and persisting an unseen milestone across launches.
