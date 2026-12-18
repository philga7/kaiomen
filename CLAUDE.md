# CLAUDE.md — kindling

Repo-specific notes for Claude. Shared coding, git, and communication rules live in `~/.claude/CLAUDE.md` and are not repeated here. Product invariants in `AGENTS.md` win over everything in this file.

## What this is

- Gamified Bible reading app for unchurched Gen Z.
- Two tracks: **The Big Story** (50 curated story units) and **The Discipline** (daily chapter reading).
- Web-first on Flutter web (responsive mobile browser); native store builds come later. See `docs/VISION.md` and `docs/DECISIONS.md`.
- Jira project **KIN** on informedcrew.atlassian.net (cloudId `ebcd227d-1f6d-4a54-a6d7-cfe70e377a50`). Details in `.cursor/rules/jira-kin.mdc`.

## Stack

- Flutter / Dart. CI pins Flutter 3.44.5 stable.
- Riverpod (`flutter_riverpod` + `riverpod_annotation`), GoRouter, Hive (offline-first).
- Firebase (Auth, Firestore, Analytics, Remote Config, Messaging) only via `lib/core/services/`, except app bootstrap (`Firebase.initializeApp` in `lib/main.dart`, plus `lib/firebase_options.dart`).
- CI: `.github/workflows/ci.yml`, job **KIN analyze & test (Flutter)**.
- Release: semantic-release on merge to `main`, as the **Semantic Release** job in `.github/workflows/ci.yml` after the analyze job passes.

## Commands

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run -d chrome
```

## Layout

| Path | What |
|------|------|
| `lib/core/{services,storage,router,theme,constants,utils,models}` | Shared app code; Firebase lives in `services/` |
| `lib/features/<feature>/{screens,providers,models}` | Feature-first modules |
| `assets/content/` | Bundled WEB Bible JSON and Big Story units |
| `test/` | Unit, widget, and repo-config tests |
| `docs/` | `ROADMAP.md`, `DECISIONS.md`, `VISION.md`, `technical_spec.md` |
| `docs/WHATS_NEW.md` | Reader-facing changelog (not semantic-release `CHANGELOG.md`) |
| `.cursor/skills/` | Repo skills; `kin-ship-loop` is the only ship entry point |

## Invariants

- Hive-first UI: show local data first; Firestore reads never block the UI.
- Firebase only behind service classes in `lib/core/services/`, never from widgets. Exception: app bootstrap in `lib/main.dart` (`Firebase.initializeApp`) and `lib/firebase_options.dart`.
- WEB Bible text is bundled; never fetched from the network in MVP.
- No leaderboards, hearts/lives, or social features in v1.
- No notifications on the user's Sabbath day (`settings.sabbath_day`).
- Colors only from `AppColors`; user-facing strings in constants.
- `setState` only for ephemeral animation state.
- No secrets: Firebase private keys, `.env`, service-account JSON.

## Ship-loop conventions

- Work hours: no agent activity Monday to Friday, 9:00am to 6:00pm America/New_York. See `AGENTS.md` `## Work hours`.
- Full ritual: `.cursor/skills/kin-ship-loop/SKILL.md`. Repo skills win over `.cursor/rules/`.
- On the same branch as the code, before push, add a dated entry to `docs/WHATS_NEW.md` for what changed for a Kaiomen reader, or write **No user-visible change.** Leave generated `CHANGELOG.md` to semantic-release.
- Claude TDD pull requests write that What's New entry themselves. `docs/ROADMAP.md`, `docs/DECISIONS.md`, `docs/VISION.md`, and repo skills wait for a Cursor catch-up pull request, once per wave. Claude does not edit those files. The catch-up does not edit What's New again.
- When a Claude pull request is behind `origin/main` or conflicts with it, do not ask @claude. Claude cannot fetch, merge, or force-push. The project bot launches a short Cursor cloud agent that rebases the existing branch onto `origin/main`, keeps every `docs/WHATS_NEW.md` entry from both sides, changes no behavior, and pushes with `git push --force-with-lease` (never a bare `--force`; stop if the lease fails). That Cursor push is what starts CI and the Opus review. No workflow edit and no new token (KIN-135).
- Order comes from `docs/ROADMAP.md`. If it and Jira disagree, **Jira wins** and ROADMAP is fixed in the same change. On a Claude TDD pull request, that fix waits for the Cursor catch-up.
- Each ticket states an Approach line: `/tdd` when the change touches one module or seam, adds no new public interfaces or dependencies, and is about 3 tasks or fewer; otherwise `/subagent-driven-development` with a plan in `.cursor/plans/`. An explicit `Approach:` line in the ticket or prompt overrides.
- One Conventional Commit per ticket (`type(KIN-N): …`). A multi-ticket PR carries one commit per ticket, and its title names every KIN key.
- PR body: Summary, ticked Test plan, CI run link, `Closes KIN-N`.
- PR flow: open PR → Claude Code reviews → resolve findings (re-review on push) → Phil says "ship it" with required checks green → merge with `gh pr merge <n> --squash --delete-branch` (Cursor and Claude builders) → Jira Done → ROADMAP.
- **Never merge without Phil's ship request.**
- Never merge PRs or push to main. Open a PR and stop; Phil decides when it merges.

## When reviewing a PR

The automatic review runs at any hour, inside the AGENTS.md work-hours window too: it only posts review comments (KIN-160).

Claude reports findings. It never approves or merges.

**Pass 1 — acceptance criteria.** Read the linked issue and the whole pull request body. If neither states acceptance criteria, say so and invent none. Report whether the diff meets each stated criterion.

**Pass 2 — repo checklist.** Apply the bullets below.

- Approach fits the ticket: `/tdd` when the change touches one module or seam, adds no new public interfaces or dependencies, and is about 3 tasks or fewer; otherwise SDD with a plan in `.cursor/plans/`. An explicit `Approach:` line in the ticket or prompt overrides.
- PR title is a Conventional Commit naming every KIN key it ships; the branch has exactly one commit per ticket. A Cursor wave catch-up is one commit whose scope lists those keys. The **PR title** check enforces that shape on open, edit, and reopen (a push never changes the title).
- CI **KIN analyze & test (Flutter)** (analyze `--fatal-infos`, tests, web build when present) is green or still running; flag a failed run, or a missing run link once CI has finished.
- Every test-plan item is ticked and backed by a test or run, except the CI item, which may be pending until CI finishes (then it needs the run link).
- Hive-first: no UI path awaits Firestore; Firebase calls only in `lib/core/services/` (bootstrap in `lib/main.dart` and `lib/firebase_options.dart` excepted); `AsyncNotifierProvider` for Firebase ops.
- Web-first: changes compile for Flutter web; no unguarded native-only plugin calls (`dart:io`, platform channels) on web paths.
- Sabbath: nothing schedules or sends notifications on `settings.sabbath_day`.
- No hardcoded hex colors in widgets; user-facing strings in constants; no v1 social/leaderboards/hearts.
- ROADMAP/DECISIONS/VISION/skills are updated when the change touches them. A Claude TDD pull request leaves them for the Cursor catch-up, once per wave. Follow-up KIN tickets are proposed.
- Every PR updates `docs/WHATS_NEW.md` with a dated entry for the reader-visible change, or states **No user-visible change.** A Cursor wave catch-up leaves it alone. Leave generated `CHANGELOG.md` alone.
- No secrets, `.env`, Firebase private keys or service-account JSON.

## When building from an issue

First check the time in America/New_York. Inside the AGENTS.md work-hours window, stop without acting.

AGENTS.md invariants still win. This section is how Claude builds when an issue mentions @claude. "When reviewing a PR" still applies when the run is a review.

- Never merge PRs or push to main. Open a PR and stop; Phil decides when it merges.
- Open the pull request yourself with `gh pr create`. Never merge. Never approve.
- Anything under `.github/workflows` goes to Cursor, not Claude.
- Write the failing test first, then make it pass. A docs-only issue may waive the failing test first when it says so.
- Run `flutter analyze --fatal-infos` and `flutter test`. Paste the pass/fail summary in the PR body.
- The PR title is a Conventional Commit with the KIN key. The body says `Closes #<issue>`.
- Update `docs/WHATS_NEW.md` per the ship-loop rule, or write **No user-visible change.** Leave `docs/ROADMAP.md`, `docs/DECISIONS.md`, `docs/VISION.md`, and repo skills for the Cursor catch-up.
- If the branch is behind `origin/main` or conflicts with it, stop. Do not fetch, merge, rebase, or force-push. Do not ask for another @claude mention. A Cursor cloud agent rebases the existing branch onto `origin/main`, keeps every What's New entry from both sides, changes no behavior, and pushes with `git push --force-with-lease`. Never a bare `--force`. If the lease fails, that agent stops.
- Never read, print, or send `CLOUDFLARE_API_TOKEN`, `CF_ACCESS_CLIENT_SECRET`, or any secret.
- No Firebase writes. No network Bible fetch.
- Stay within the issue's scope. Propose anything else in the PR body.
