# KIN-76 — Web-first repo docs (SDD plan)

**Spec:** [KIN-76](https://informedcrew.atlassian.net/browse/KIN-76) + Phil's 2026-10-20 comment: remaining work is a full README refresh, the `docs/technical_spec.md` header refresh, the GitHub repo description (proposed in the PR body; repo settings untouched), and deleting the root `.cursorrules`. Keep `AGENTS.md` consistent. Keep `docs/ROADMAP.md` in sync with Jira.

**Branch:** `feat/kin-76-82-88-web-first` (PR B; batch with KIN-82 and KIN-88, which are already committed on this branch).

## Global Constraints

- Web-first on **Flutter web** is the primary target; native iOS/Android store builds are **native-later**. No rewrite. Source of truth: `docs/VISION.md`, `docs/DECISIONS.md`.
- Do not edit `docs/VISION.md`, `lib/`, or `lib/firebase_options.dart` (web Firebase options are KIN-77).
- Web boot currently fails at Firebase init (`lib/firebase_options.dart` throws `UnsupportedError` on web) until [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77). `flutter build web --release` succeeds today.
- Flutter pinned at **3.44.5** stable (CI). CI job **KIN analyze & test (Flutter)** runs analyze `--fatal-infos`, `flutter test`, `flutter build web --release`.
- Product invariants stay: Hive-first, Firebase behind services, bundled WEB Bible, no v1 social/leaderboards/hearts, no notifications on `settings.sabbath_day`.
- Plain, concise prose matching existing docs (`docs/VISION.md` tone). No marketing fluff, no emojis.
- Jira is the status source of truth. Live statuses (2026-10-22): KIN-75 In Progress; KIN-76, KIN-82, KIN-88, KIN-90 In Progress; KIN-56, KIN-57, KIN-77 To Do (Phil has not yet confirmed the Firebase console work).
- Every task runs `flutter analyze --fatal-infos` and `flutter test test/repo/` before committing. Final history is squashed by the controller to one commit `docs(KIN-76): …`.

## Task 1: README refresh

Replace the Flutter template `README.md` entirely. Sections:
1. `# Kindling` + 2–3 sentence pitch (gamified Bible reading for unchurched Gen Z; tone curious, not preachy; two tracks with one-line descriptions).
2. `## Platform` — web-first responsive app on Flutter web (mobile browser first, desktop supported); native store builds later; links to `docs/VISION.md` and `docs/DECISIONS.md`.
3. `## Status` — early build; vertical slice in progress; web boot blocked on Firebase web config (KIN-77 link); order lives in `docs/ROADMAP.md`, status in Jira KIN.
4. `## Getting started` — prerequisites (Flutter 3.44.5 stable, Chrome); bash block: `flutter pub get`, `flutter analyze --fatal-infos`, `flutter test`, `flutter build web --release`, `flutter run -d chrome`; one line: `flutter run -d chrome` currently stops at Firebase initialization until KIN-77 lands; `flutter build web` already compiles.
5. `## Project layout` — 4–6 bullets (`lib/core/`, `lib/features/<feature>/`, `assets/content/`, `tool/`, `test/`, `docs/`).
6. `## Docs` — bullet links: VISION, DECISIONS, ROADMAP, technical_spec, AGENTS.md (agent/architecture rules), CONTRIBUTING.md (commits, CI, releases).
7. `## Tracking` — Jira project KIN on informedcrew.atlassian.net; one line.

Remove the stray duplicate `# kindling` at the end. Verify every linked path exists.

## Task 2: technical_spec.md header + platform sections

In `docs/technical_spec.md` only:
- Title block: keep `# Technical Specification — Bible Reading App (MVP)`; change subtitle to `## Development Brief v1.1 (web-first)`. Replace the intro paragraph (which tells readers to paste sections into `.cursorrules`) with: this is the technical brief behind KIN stories; as of 2026-10-20 the primary target is **Flutter web** (responsive mobile browser), native iOS/Android store builds are native-later; where this document still describes store-only steps (TestFlight, App Store, Play, APNs, Sign in with Apple requirements) treat them as native-later; agent rules live in `AGENTS.md`; decisions in `docs/DECISIONS.md`.
- §1 Project Overview first sentence: "A gamified Bible reading app, shipped first as a responsive Flutter web app (mobile and desktop browsers), for unchurched users…" keep the rest.
- §2 Tech Stack table: Framework row → `Flutter (Dart), Flutter web first` / `One codebase; web primary, iOS/Android later`. IDE row → `Cursor` / `Cursor for Dart/Flutter; Xcode only for native-later signing/TestFlight`. Authentication row note → `Google + anonymous on web (popup/redirect); Sign in with Apple when native ships`. Notifications row note → append `; web behaviour pending KIN-86`. Icons and Splash rows → append `(native-later; web icons/manifest via KIN-81)`. Leave other rows.
- §11 `.cursorrules File`: retitle `## 11. Agent rules` and replace the body with: agent and architecture rules live in `AGENTS.md` (plus `.cursor/rules/` and `.cursor/skills/`); the legacy `.cursorrules` file was removed under KIN-76. Then a short list "Spec constraints not restated in AGENTS.md": Bible passage text is pre-loaded — never generate or modify it; RevenueCat is wired but inactive in MVP; at most one calm reminder notification per day (and none on the Sabbath day).
- Do not touch other sections. Ensure the table of contents (if any) still matches the §11 title.

## Task 3: Retire root `.cursorrules`

- Fold the only `.cursorrules` facts missing from `AGENTS.md` into `AGENTS.md`: Big Story units live at `assets/content/big_story/story_NNN_*.json` (add to the Project overview list item for The Big Story or the WEB Bible line); Confluence space key **KIN** (add to the `## Jira` section, e.g. "Confluence space: KIN"). Nothing else changes in AGENTS.md except as listed here.
- Repoint every reference to `.cursorrules` at `AGENTS.md`: `docs/AGENT_SKILLS.md` (two lines: "Product hard don'ts in `AGENTS.md` / `.cursorrules`" → "in `AGENTS.md`"), `.cursor/skills/frontend-design/SKILL.md` ("Product don'ts in `AGENTS.md` / `.cursorrules` still win." → "Product don'ts in `AGENTS.md` still win."), and `skills-overrides/frontend-design.patch` (the same `+` line, so the recorded override matches the local skill). Do not hand-edit other patch lines; keep the patch's hunk header counts valid (the replaced line is one line for one line).
- Delete `.cursorrules` (`git rm`).
- Add `test/repo/agent_docs_test.dart` (TDD — red first): `.cursorrules` does not exist; `AGENTS.md` contains `story_NNN_*.json` and `Confluence`; no file among `AGENTS.md`, `docs/AGENT_SKILLS.md`, `.cursor/skills/frontend-design/SKILL.md`, `skills-overrides/frontend-design.patch`, `docs/technical_spec.md`, `README.md` contains the string `.cursorrules` except `docs/technical_spec.md`'s single "removed under KIN-76" sentence (assert technical_spec mentions it at most once).
- `rg -n "cursorrules"` across the repo (excluding `.git`, `build/`, `.superpowers/`, `.cursor/plans/`) must show only the technical_spec sentence and the new test.

## Task 4: ROADMAP sync with Jira

In `docs/ROADMAP.md` only:
- "Current next" table: KIN-76 row summary → `Docs: README / technical_spec / remove .cursorrules — **In Progress** (PR with KIN-82, KIN-88)`; KIN-82 row summary append ` — **In Progress**`; KIN-56/KIN-57 row append ` — To Do; Philip confirming console work`; KIN-77 row append ` — **blocked by KIN-56/57**`. Add a row after KIN-82 for KIN-88 with order `4b`: `Ship-loop skill: multi-ticket PRs, DECISIONS/VISION sync, Claude review step — **In Progress**`.
- Replace the "Proposed first ship batch" line with: `**In flight:** KIN-76 + KIN-82 + KIN-88 (one PR) after KIN-90 (Claude review). **Then:** KIN-56/57 console work → KIN-77 (Firebase web) → KIN-81 (web shell branding).`
- KIN-75 table: KIN-77 row summary append ` — **blocked by KIN-56/57**` (keep its order number; the KIN-75 table is epic-local order, "Current next" is the cross-epic order); KIN-76/82/88 summaries append ` — **In Progress**`.
- "After the slice / web shell" table: remove the KIN-80 row (it stays in the KIN-75 table) and re-letter the remaining rows A–E in order.
- Sequence table: KIN-75 status stays **Active** (Jira: In Progress).
- Under "Agent rules of thumb" add item 6: `Jira's backlog Rank still lists KIN-75 children below the native-later epics; until Phil re-ranks them, this file's order wins for sequencing (status still comes from Jira).`
- Do not add a KIN-90 row (it arrives with the KIN-90 PR).
