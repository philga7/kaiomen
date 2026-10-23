# KIN roadmap (agent pointer)

Single place for **item ordering**. Jira remains the status source of truth; this file is the preferred sequence when a new thread asks “what’s next?”

Tracker: **KIN** on [informedcrew.atlassian.net](https://informedcrew.atlassian.net). Prefer JQL `project = KIN`.

Product direction: [VISION.md](VISION.md) · decisions: [DECISIONS.md](DECISIONS.md).  
Full path-forward plan (pre–web-first detail): [docs/plans/kin_post-ui_path.plan.md](plans/kin_post-ui_path.plan.md).

## Current next

UI epic is Done. Vertical-slice foundation (KIN-19/17/23/16) is Done. **Platform decision:** web-first on Flutter web ([KIN-75](https://informedcrew.atlassian.net/browse/KIN-75); [DECISIONS.md](DECISIONS.md)).

| Order | Key | Summary |
|-------|-----|---------|
| Done | [KIN-19](https://informedcrew.atlassian.net/browse/KIN-19) | `XPCalculator` + `DateUtils` (pure Dart; Sabbath/grace math) |
| Done | [KIN-17](https://informedcrew.atlassian.net/browse/KIN-17) | Hive schema + adapters (`settings`, `stats`, progress) |
| Done | [KIN-23](https://informedcrew.atlassian.net/browse/KIN-23) | Bundle WEB Bible JSON; load in chapter reader |
| Done | [KIN-16](https://informedcrew.atlassian.net/browse/KIN-16) | DisciplineProvider + wire chapter reader (Hive via `LocalStoreService`) |
| Done | [KIN-71](https://informedcrew.atlassian.net/browse/KIN-71) | Bug: pubspec asset dirs missing from clean checkouts |
| Done | [KIN-70](https://informedcrew.atlassian.net/browse/KIN-70) | Flutter CI + semantic-release on main |
| Done | [KIN-90](https://informedcrew.atlassian.net/browse/KIN-90) | Claude Code PR review (CLAUDE.md + claude-review.yml) |
| Done | [KIN-76](https://informedcrew.atlassian.net/browse/KIN-76) | Docs: README / technical_spec / remove .cursorrules |
| Done | [KIN-82](https://informedcrew.atlassian.net/browse/KIN-82) | CI: `flutter build web --release` on analyze & test job |
| Done | [KIN-88](https://informedcrew.atlassian.net/browse/KIN-88) | Ship-loop skill: multi-ticket PRs, DECISIONS/VISION sync, Claude review step |
| Done | [KIN-56](https://informedcrew.atlassian.net/browse/KIN-56) | Firebase console: web app `kindling-web` registered |
| Done | [KIN-57](https://informedcrew.atlassian.net/browse/KIN-57) | Auth providers Google/Apple/Anonymous; Vercel domains still to add ([KIN-83](https://informedcrew.atlassian.net/browse/KIN-83)) |
| Shipped (PR open) | [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77) | Web `firebase_options` + Chrome boot — Done on merge |
| **1** | [KIN-78](https://informedcrew.atlassian.net/browse/KIN-78) / [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) | Plugin web guards + brand web shell |
| **2** | [KIN-13](https://informedcrew.atlassian.net/browse/KIN-13) / [KIN-14](https://informedcrew.atlassian.net/browse/KIN-14) | StreakProvider + XPProvider (close the vertical slice) |
| — | [KIN-72](https://informedcrew.atlassian.net/browse/KIN-72) | Chore: pin `conventional-changelog-conventionalcommits` to ^9.3.1 (release notes) |
| — | [KIN-73](https://informedcrew.atlassian.net/browse/KIN-73) | Deferred: enforce CI on main (GitHub Pro); trigger → before first **public web deploy** |

**Next:** KIN-78/81 (plugin web guards, web shell branding) → KIN-13/14 (StreakProvider + XPProvider).

Do not open polish/store epics ([KIN-7](https://informedcrew.atlassian.net/browse/KIN-7)–[KIN-9](https://informedcrew.atlassian.net/browse/KIN-9), [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12)) as current work — they are **native-later** ([KIN-89](https://informedcrew.atlassian.net/browse/KIN-89)).

### Web-first epic ([KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)) — preferred order

| Order | Key | Summary | Approach |
|-------|-----|---------|----------|
| 1 | [KIN-76](https://informedcrew.atlassian.net/browse/KIN-76) | Docs: VISION, DECISIONS, README/AGENTS/spec, remove `.cursorrules` — **Done** | SDD |
| 1b | [KIN-90](https://informedcrew.atlassian.net/browse/KIN-90) | Claude Code PR review (CLAUDE.md + claude-review.yml) — **Done** | SDD |
| 2 | [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77) | Firebase web app + web `firebase_options` — **shipped, PR open** | SDD |
| 3 | [KIN-82](https://informedcrew.atlassian.net/browse/KIN-82) | CI `flutter build web --release` — **Done** | TDD |
| 4 | [KIN-78](https://informedcrew.atlassian.net/browse/KIN-78) | Audit native-only plugins for web | SDD |
| 5 | [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) | Brand web shell (index/manifest/icons) | SDD |
| 6 | [KIN-79](https://informedcrew.atlassian.net/browse/KIN-79) | Responsive app shell + breakpoints | SDD |
| 7 | [KIN-80](https://informedcrew.atlassian.net/browse/KIN-80) | Router: onboarding gate + browser URL/back (replaces Router gap) | SDD |
| 8 | [KIN-88](https://informedcrew.atlassian.net/browse/KIN-88) | Ship-loop skill: multi-ticket PRs, DECISIONS/VISION, Atlassian MCP name — **Done** | TDD |
| 9 | [KIN-89](https://informedcrew.atlassian.net/browse/KIN-89) | Re-baseline store-shaped tickets native-later | SDD |
| 10 | [KIN-85](https://informedcrew.atlassian.net/browse/KIN-85) | Browser storage durability (persist + guest nudge) | SDD |
| 11 | [KIN-84](https://informedcrew.atlassian.net/browse/KIN-84) | Faster Bible loading on web (split/lazy-load + cache) | SDD |
| 12 | [KIN-86](https://informedcrew.atlassian.net/browse/KIN-86) | Decision: notifications on web (Web Push vs defer) | TDD |
| 13 | [KIN-87](https://informedcrew.atlassian.net/browse/KIN-87) | Browser smoke tests (agent-browser or integration) | SDD |
| 14 | [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83) | Deploy Flutter web to Vercel + PR previews — **In Progress** (decision recorded); production **blocked by KIN-58** | SDD |
| 15 | [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94) | Decision: production web URL / custom domain on Vercel (before the KIN-83 production deploy) | TDD |
| 16 | [KIN-91](https://informedcrew.atlassian.net/browse/KIN-91) | Web performance budget: renderer, bundle size, offline app shell | SDD |
| 17 | [KIN-92](https://informedcrew.atlassian.net/browse/KIN-92) | Web accessibility + semantics/meta tags pass | SDD |
| 18 | [KIN-95](https://informedcrew.atlassian.net/browse/KIN-95) | Repo test: relative Markdown links resolve | TDD |
| — | [KIN-93](https://informedcrew.atlassian.net/browse/KIN-93) | Web analytics events (GA4) for KIN-6 — under KIN-6, after KIN-77 | SDD |

### After the slice / web shell

| Order | Key | Summary |
|-------|-----|---------|
| A | [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)–[KIN-27](https://informedcrew.atlassian.net/browse/KIN-27) | AuthService + wire sign-in (web: popup/redirect; guest→account = durability) |
| B | [KIN-15](https://informedcrew.atlassian.net/browse/KIN-15) / Big Story slice | BigStoryProvider + a few story JSON units before full 50 |
| C | [KIN-18](https://informedcrew.atlassian.net/browse/KIN-18) + [KIN-58](https://informedcrew.atlassian.net/browse/KIN-58) | Firestore sync (web offline persistence) + security rules — rules before the public Vercel deploy |
| D | [KIN-67](https://informedcrew.atlassian.net/browse/KIN-67) / [KIN-68](https://informedcrew.atlassian.net/browse/KIN-68) | Hive hardening — must land before first **public web deploy** |
| E | [KIN-69](https://informedcrew.atlassian.net/browse/KIN-69) | WEB builder validation hardening — before the asset is regenerated |

## Sequence (build order)

| Status | Phase | Epic | Key | Notes |
|--------|-------|------|-----|--------|
| Done | UI | Remaining Screens | [KIN-10](https://informedcrew.atlassian.net/browse/KIN-10) | Screen shells + nav; children KIN-51–55 Done |
| **Active** | Platform | Web-first responsive app | [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75) | Flutter web enablement; see table above |
| **Active** | 1 — Foundation | Firebase & Security | [KIN-11](https://informedcrew.atlassian.net/browse/KIN-11) | Console + auth providers Done (KIN-56/57); rules (KIN-58) next |
| **Active** | 1 — Foundation | Data Layer | [KIN-1](https://informedcrew.atlassian.net/browse/KIN-1) | Hive (KIN-17 Done) → providers (KIN-16 Done) → Firestore sync |
| **Active** | 1 — Foundation | Content Pipeline | [KIN-2](https://informedcrew.atlassian.net/browse/KIN-2) | WEB Bible first; full Big Story is long pole; web load perf KIN-84 |
| Next | 2 — Functional MVP | Authentication | [KIN-3](https://informedcrew.atlassian.net/browse/KIN-3) | Firebase console done (KIN-56/57); web popup/redirect |
| Later | 3 | Gamification Logic | [KIN-4](https://informedcrew.atlassian.net/browse/KIN-4) | UI/celebration on top of KIN-13/14 |
| Later | 3 | Notifications | [KIN-5](https://informedcrew.atlassian.net/browse/KIN-5) | Pending web decision KIN-86; Sabbath suppression remains |
| Later | 4 — Polish | Analytics / Lottie / Dark / Icon | [KIN-6](https://informedcrew.atlassian.net/browse/KIN-6)–[KIN-9](https://informedcrew.atlassian.net/browse/KIN-9) | Overlap as features land; icon/splash partly via KIN-81 on web |
| **Native-later** | 5 — Ship | Pre-Submission & QA | [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12) | Store/TestFlight path; re-baseline KIN-89 (KIN-59/62/64/65/66, KIN-49/50) |

### Content strategy (locked)

- Ship a **vertical slice** (Mark + a few Big Story units) before waiting on GenAI pipeline / theological review for all 50 stories ([KIN-21](https://informedcrew.atlassian.net/browse/KIN-21), [KIN-22](https://informedcrew.atlassian.net/browse/KIN-22)).
- WEB text stays **bundled local JSON** — never fetch from network in MVP (web may split/lazy-load/cache the asset — [KIN-84](https://informedcrew.atlassian.net/browse/KIN-84)).
- RevenueCat stays inactive (not in epic scope for MVP).

## Agent rules of thumb

1. Read this file before inventing a “next ticket” from open To Do alone.
2. Confirm live status with Jira (`statusCategory != Done`); if this file and Jira disagree, **Jira wins** and update this file in the same change set when you learn the board moved.
3. Ship via `/kin-ship-loop`. Mid-epic discoveries → new KIN items, not silent rewrites of Done work.
4. Product invariants stay Hive-first + Firebase behind services ([AGENTS.md](../AGENTS.md), [VISION.md](VISION.md)).
5. Prefer the detailed dependency notes in [kin_post-ui_path.plan.md](plans/kin_post-ui_path.plan.md) when sequencing inside a foundation epic; prefer the KIN-75 table for web-first work.
6. Jira's backlog Rank still lists KIN-75 children below the native-later epics; until Phil re-ranks them, this file's order wins for sequencing (status still comes from Jira).
