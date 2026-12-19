# KIN-170 — Reading history log (Hive-first ledger)

Approach: `/subagent-driven-development` (new model, Hive adapter, provider).

## Goal

An append-only, local, dated log of what the reader did, for the Home "Your ledger" list and the Profile ledger (KIN-167 children). No screens in this ticket.

## Tasks

1. **Model** — `lib/features/ledger/models/ledger_entry.dart`: `LedgerEntry` (id, local ISO `date`, `kind`, `title`, optional `detail`, `xp` nullable for rest days, `recordedAt` for order inside a day). `LedgerEntryKind { chapterRead, storyCompleted, quizScored, restDay }`. Firestore-safe `toMap`/`fromMap` so KIN-18 can sync it without migration.
2. **Storage** — Hive type id 5, box `ledger`, one record per entry keyed by its stable id. `LocalStoreService.readLedgerEntries()` / `writeLedgerEntry()`. Pin the new id and box name in `hive_format_pin_test`.
3. **Provider** — `lib/features/ledger/providers/ledger_provider.dart`: `ledgerProvider` reads Hive only. `LedgerLog` state, newest first, with `recent(n)` and `byMonth()`. `record` adds in memory, writes Hive, and removes the entry again if the write fails (as in KIN-148), then rethrows. Dates come from `streakClockProvider` and `DateUtils.calendarDay`.
4. **Write points** (ledger failures never fail the reader's action):
   - `DisciplineNotifier.markChapterRead` → `chapterRead`, title "Genesis 1", XP 0 (chapters pay no XP today).
   - Story reader "Continue to Summary" → `storyCompleted`, XP 0 (the story's XP is paid with the quiz).
   - `QuizResultsNotifier.recordFinish` → `quizScored`, detail "Quiz 2 of 2", XP = what this finish paid (0 on a retake that earns nothing).
   - `StreakNotifier.recordReading` → one `restDay` per Sabbath day the streak carried over, id `rest-YYYY-MM-DD` so it is recorded once.
5. **No back-fill** — an install with no box contents gets an empty list.

## Tests

Model round trip; each write point; ordering; month grouping; rest day once; 0 XP retake; failed Hive write rolls back; empty log on old installs.
