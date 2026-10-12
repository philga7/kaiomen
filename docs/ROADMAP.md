# KIN roadmap (agent pointer)

Single place for **item ordering**. Jira remains the status source of truth; this file is the preferred sequence when a new thread asks “what’s next?”

Tracker: **KIN** on [informedcrew.atlassian.net](https://informedcrew.atlassian.net). Prefer JQL `project = KIN`.

Full path-forward plan: [docs/plans/kin_post-ui_path.plan.md](plans/kin_post-ui_path.plan.md).

## Current next

UI epic is Done. **KIN-19** (`XPCalculator` + `DateUtils`) is Done. **KIN-17** (Hive schema + `LocalStoreService`) is Done ([#11](https://github.com/philga7/kindling/pull/11)). **KIN-23** (bundled WEB Bible + chapter reader on real text) is Done ([#14](https://github.com/philga7/kindling/pull/14)). **KIN-16** (DisciplineProvider; Mark as Read persists to Hive) is Done ([#16](https://github.com/philga7/kindling/pull/16)). App still has no AuthService and no Big Story assets. Finish the **vertical slice**: read a chapter → mark read → persist offline (done) → streak/XP update.

| Order | Key | Summary |
|-------|-----|---------|
| Done | [KIN-19](https://informedcrew.atlassian.net/browse/KIN-19) | `XPCalculator` + `DateUtils` (pure Dart; Sabbath/grace math) |
| Done | [KIN-17](https://informedcrew.atlassian.net/browse/KIN-17) | Hive schema + adapters (`settings`, `stats`, progress) |
| Done | [KIN-23](https://informedcrew.atlassian.net/browse/KIN-23) | Bundle WEB Bible JSON; load in chapter reader |
| Done | [KIN-16](https://informedcrew.atlassian.net/browse/KIN-16) | DisciplineProvider + wire chapter reader (reads/writes via `LocalStoreService`; book name ↔ slug via `BibleContentService.loadBooks()`) |
| — | [KIN-71](https://informedcrew.atlassian.net/browse/KIN-71) | Bug: pubspec asset dirs `big_story/` and `animations/` missing from clean checkouts — land before [KIN-70](https://informedcrew.atlassian.net/browse/KIN-70) CI — **Done** |
| **1** | [KIN-56](https://informedcrew.atlassian.net/browse/KIN-56) / [KIN-57](https://informedcrew.atlassian.net/browse/KIN-57) | Firebase console + Auth providers (manual console work; parallel with KIN-13/14) |
| **2** | [KIN-13](https://informedcrew.atlassian.net/browse/KIN-13) / [KIN-14](https://informedcrew.atlassian.net/browse/KIN-14) | StreakProvider + XPProvider (hook into Mark as Read to close the slice) |
| — | [KIN-70](https://informedcrew.atlassian.net/browse/KIN-70) | Chore: Flutter CI on PR + main, semantic-release on main, CI-gated merges *(informed-news hygiene; see [CONTRIBUTING.md](../CONTRIBUTING.md))* — **Done** |

Start at **KIN-13/14** for code (with **KIN-56/57** console setup in parallel) unless the user names another key. Do not open polish/ship epics ([KIN-7](https://informedcrew.atlassian.net/browse/KIN-7)–[KIN-9](https://informedcrew.atlassian.net/browse/KIN-9), [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12)) until Phases 1–2 are substantially complete.

### After the slice above

| Order | Key | Summary |
|-------|-----|---------|
| 5 | [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)–[KIN-26](https://informedcrew.atlassian.net/browse/KIN-26) | AuthService + wire sign-in (guest → upgrade) |
| 6 | Router gap | First-launch → onboarding gate (no Jira story yet) |
| 7 | [KIN-15](https://informedcrew.atlassian.net/browse/KIN-15) / Big Story slice | BigStoryProvider + a few story JSON units before full 50 |
| 8 | [KIN-18](https://informedcrew.atlassian.net/browse/KIN-18) + [KIN-58](https://informedcrew.atlassian.net/browse/KIN-58) | Firestore sync service (needs a uid from auth) + security rules — rules land before sync writes to prod |
| 9 | [KIN-67](https://informedcrew.atlassian.net/browse/KIN-67) / [KIN-68](https://informedcrew.atlassian.net/browse/KIN-68) | Hive hardening from the KIN-17 review: startup recovery + pin persisted format — must land before first TestFlight |
| 10 | [KIN-69](https://informedcrew.atlassian.net/browse/KIN-69) | WEB builder validation hardening from the KIN-23 review — before the asset is ever regenerated |

## Sequence (build order)

| Status | Phase | Epic | Key | Notes |
|--------|-------|------|-----|--------|
| Done | UI | Remaining Screens | [KIN-10](https://informedcrew.atlassian.net/browse/KIN-10) | Screen shells + nav; children KIN-51–55 Done |
| **Active** | 1 — Foundation | Firebase & Security | [KIN-11](https://informedcrew.atlassian.net/browse/KIN-11) | Console, rules, auth providers |
| **Active** | 1 — Foundation | Data Layer | [KIN-1](https://informedcrew.atlassian.net/browse/KIN-1) | Hive (KIN-17 Done) → providers (KIN-16 Done) → Firestore sync |
| **Active** | 1 — Foundation | Content Pipeline | [KIN-2](https://informedcrew.atlassian.net/browse/KIN-2) | WEB Bible first; full Big Story is long pole |
| Next | 2 — Functional MVP | Authentication | [KIN-3](https://informedcrew.atlassian.net/browse/KIN-3) | After Firebase console; wire real auth |
| Later | 3 | Gamification Logic | [KIN-4](https://informedcrew.atlassian.net/browse/KIN-4) | UI/celebration on top of KIN-13/14 |
| Later | 3 | Notifications | [KIN-5](https://informedcrew.atlassian.net/browse/KIN-5) | Sabbath suppression is a product rule |
| Later | 4 — Polish | Analytics / Lottie / Dark / Icon | [KIN-6](https://informedcrew.atlassian.net/browse/KIN-6)–[KIN-9](https://informedcrew.atlassian.net/browse/KIN-9) | Overlap Phase 3 as features land |
| Later | 5 — Ship | Pre-Submission & QA | [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12) | Not until Phases 1–2 are real |

### Content strategy (locked)

- Ship a **vertical slice** (Mark + a few Big Story units) before waiting on GenAI pipeline / theological review for all 50 stories ([KIN-21](https://informedcrew.atlassian.net/browse/KIN-21), [KIN-22](https://informedcrew.atlassian.net/browse/KIN-22)).
- WEB text stays **bundled local JSON** — never fetch from network in MVP.
- RevenueCat stays inactive (not in epic scope for MVP).

## Agent rules of thumb

1. Read this file before inventing a “next ticket” from open To Do alone.
2. Confirm live status with Jira (`statusCategory != Done`); if this file and Jira disagree, **Jira wins** and update this file in the same change set when you learn the board moved.
3. Ship via `/kin-ship-loop`. Mid-epic discoveries → new KIN items, not silent rewrites of Done work.
4. Product invariants stay Hive-first + Firebase behind services ([AGENTS.md](../AGENTS.md), `.cursorrules`).
5. Prefer the detailed dependency notes in [kin_post-ui_path.plan.md](plans/kin_post-ui_path.plan.md) when sequencing inside an epic.
