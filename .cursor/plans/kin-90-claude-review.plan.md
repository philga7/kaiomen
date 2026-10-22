# KIN-90 — Claude Code PR review (SDD plan)

**Spec:** [KIN-90](https://informedcrew.atlassian.net/browse/KIN-90) (parent epic KIN-75). Reference implementation: `philga7/informed-brain` PR 14 (`CLAUDE.md`, `.github/workflows/claude-review.yml`, `tests/test_claude_review.py`).

**Branch:** `feat/kin-90-claude-review` (PR A; ships alone so the action can review later PRs — the action skips review on the PR that first introduces the workflow).

## Global Constraints

- Workflow uses `anthropics/claude-code-action@v1`.
- Auth is exactly `claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}`. No `anthropic_api_key`. No secrets or tokens in the repo.
- Model pinned via `claude_args` with `--model claude-sonnet-5-5` on both jobs.
- Triggers: `pull_request` types `[opened, synchronize, reopened, ready_for_review]`; `issue_comment` `[created]`; `pull_request_review_comment` `[created]`. Automatic review job runs only when `github.event.pull_request.draft == false`. Mention job runs only when the comment body contains `@claude` and the PR is not a draft.
- Permissions: `contents: read`, `pull-requests: write`, `issues: write`, `id-token: write` (the action's GitHub App token path needs `id-token`). Nothing else.
- Review job may only comment: prompt says never approve, never request a merge, never push or commit; `--disallowedTools` blocks `Bash(git push:*)`, `Bash(git commit:*)`, `Bash(gh pr merge:*)`, `Bash(gh pr review:*)`; `--allowedTools` is limited to inline comments + `gh pr comment|diff|view`.
- `CLAUDE.md` is Kindling-specific. It does **not** copy shared rules from `~/.claude/CLAUDE.md`; it says those live there.
- Tests are Dart (`flutter_test`), read repo files with `dart:io` relative to the project root, and live under `test/repo/`. They must pass `flutter analyze --fatal-infos`.
- Final branch history is squashed to exactly one commit: `ci(KIN-90): add Claude Code PR review` (controller does the squash).

## Task 1: Workflow + guard test

TDD. Write `test/repo/claude_review_workflow_test.dart` first (red), then `.github/workflows/claude-review.yml` (green).

Test (group `claude-review.yml`) asserts on the workflow text:
- contains `anthropics/claude-code-action@v1`
- contains `claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}`; does not contain `anthropic_api_key`
- `--model claude-sonnet-5-5` appears exactly twice (both jobs)
- contains each of `opened`, `synchronize`, `reopened`, `ready_for_review`, `issue_comment`, `pull_request_review_comment`, `@claude`, `draft == false`
- contains `contents: read`, `pull-requests: write`, `issues: write`, `id-token: write`; does not contain `contents: write`
- review prompt mentions `When reviewing a PR`, contains `never approve` (case-insensitive), `gh pr comment`
- `--disallowedTools` line contains `Bash(git push:*)`, `Bash(git commit:*)`, `Bash(gh pr merge:*)`, `Bash(gh pr review:*)`

Workflow shape: mirror informed-brain's file exactly (jobs `review` named `claude-review`, `mention` named `claude-mention`; `actions/checkout@v7` with `fetch-depth: 1`; `allowed_bots: "cursor[bot]"` on the review job only, with the same two-line comment explaining it), with the review prompt text:

```
REPO: ${{ github.repository }}
PR NUMBER: ${{ github.event.pull_request.number }}

This is an automatic pull request review. Read CLAUDE.md and review
this pull request against its "When reviewing a PR" section. Post
findings as pull request comments: a summary with `gh pr comment`,
and inline comments for specific lines.

On this automatic review run, never approve the pull request, never
request a merge, and never push commits. Do not run
`gh pr review --approve`, `gh pr merge`, `git commit`, or `git push`.
```

Commit: `test(KIN-90): claude review workflow guards` then `ci(KIN-90): claude review workflow` (or one commit; controller squashes).

## Task 2: CLAUDE.md

Create repo-root `CLAUDE.md` (Kindling-specific; ~60–90 lines). Extend the Task 1 test file with a group `CLAUDE.md` asserting it contains `## When reviewing a PR`, `never approves or merges`, `~/.claude/CLAUDE.md`, `Sabbath`, `Hive`, `docs/ROADMAP.md`, `Jira wins`.

Sections, in order:
1. `# CLAUDE.md — kindling` + one paragraph: repo-specific notes; shared rules live in `~/.claude/CLAUDE.md`; product invariants in `AGENTS.md` win over everything here.
2. `## What this is` — gamified Bible reading app for unchurched Gen Z; two tracks (The Big Story, The Discipline); **web-first on Flutter web** (native later) — link `docs/VISION.md`, `docs/DECISIONS.md`. Jira project **KIN** (informedcrew.atlassian.net, cloudId `ebcd227d-1f6d-4a54-a6d7-cfe70e377a50`), details in `.cursor/rules/jira-kin.mdc`.
3. `## Stack` — Flutter/Dart (CI pins Flutter 3.44.5 stable), Riverpod (`flutter_riverpod` + `riverpod_annotation`), GoRouter, Hive (offline-first), Firebase (Auth, Firestore, Analytics, Remote Config) only via `lib/core/services/`. CI: `.github/workflows/ci.yml` job **KIN analyze & test (Flutter)**. Release: semantic-release on merge to `main`.
4. `## Commands` — bash block: `flutter pub get`, `flutter analyze --fatal-infos`, `flutter test`, `flutter run -d chrome`.
5. `## Layout` — short table: `lib/core/{services,storage,router,theme,constants,utils,models}`, `lib/features/<feature>/{screens,providers,models}`, `assets/content/` (bundled WEB Bible JSON + Big Story units), `test/`, `docs/` (`ROADMAP.md`, `DECISIONS.md`, `VISION.md`, `technical_spec.md`), `.cursor/skills/` (repo skills; `kin-ship-loop` is the only ship entry point).
6. `## Invariants` — Hive-first UI, Firestore never blocks; Firebase only behind services; WEB Bible bundled, never fetched in MVP; no leaderboards/hearts/social in v1; no notifications on the user's Sabbath day (`settings.sabbath_day`); colors only from `AppColors`; user-facing strings in constants; `setState` only for ephemeral animation state; no secrets (Firebase private keys, `.env`, service-account JSON).
7. `## Ship-loop conventions` — full ritual in `.cursor/skills/kin-ship-loop/SKILL.md`; repo skills win over `.cursor/rules/`. Order from `docs/ROADMAP.md`; if it and Jira disagree, **Jira wins** and ROADMAP is fixed in the same change. Approach line per ticket (TDD vs SDD rule). One Conventional Commit per ticket, `type(KIN-N): …`. PR body: Summary, ticked Test plan, CI run link, `Closes KIN-N`. PR flow: open PR → Claude Code reviews → resolve findings (re-review on push) → Phil's ship request → squash-merge with CI green → Jira Done → ROADMAP. **Never merge without Phil's ship request.**
8. `## When reviewing a PR` — first line: `Claude reports findings. It never approves or merges.` Then bullets:
   - Approach (TDD/SDD) fits the ticket; SDD has a plan in `.cursor/plans/`.
   - PR title is a Conventional Commit naming every KIN key it ships; one commit per ticket.
   - CI **KIN analyze & test (Flutter)** is green (analyze `--fatal-infos`, tests, web build when present) with a run link.
   - Every test-plan item is ticked and backed by a test or run.
   - Hive-first: no UI path awaits Firestore; Firebase calls only in `lib/core/services/`; `AsyncNotifierProvider` for Firebase ops.
   - Web-first: changes compile for Flutter web; no unguarded native-only plugin calls (`dart:io`, platform channels) on web paths.
   - Sabbath: nothing schedules or sends notifications on `settings.sabbath_day`.
   - No hardcoded hex colors in widgets; user-facing strings in constants; no v1 social/leaderboards/hearts.
   - ROADMAP/DECISIONS/VISION updated when the change touches them; follow-up KIN tickets proposed.
   - No secrets, `.env`, Firebase private keys or service-account JSON.

Commit: `docs(KIN-90): CLAUDE.md review contract`.

## Task 3: DECISIONS, ROADMAP, AGENTS pointer

- `docs/DECISIONS.md`: new top entry (above 2026-10-20) `## 2026-10-22 — Claude Code reviews pull requests before Phil ships`, in the existing file's style (**Status:** Accepted, **Jira:** KIN-90 link, Context / Decision / Consequences). Decision bullets: `CLAUDE.md` "When reviewing a PR" is the review contract; workflow file/action/triggers/draft skip; OAuth secret only; model pin `claude-sonnet-5-5` via `claude_args --model`; review only comments (never approves, merges, pushes, commits); a push re-runs review. Ship order line verbatim: `Ship order: open PR → automatic Claude Code review → resolve findings (re-review runs on push) → Phil's ship request → squash-merge with CI green → Jira Done → ROADMAP. **Never merge without Phil's ship request.**` Consequences: the PR that introduces the workflow is not reviewed (action requires the workflow on `main`); later PRs are.
- `docs/ROADMAP.md`: add a row for KIN-90 to the KIN-75 table directly after KIN-76 (order number `1b`, summary `Claude Code PR review (CLAUDE.md + claude-review.yml)`, approach `SDD`).
- `AGENTS.md`: after the "CI runs …" sentence add: `Non-draft PRs also get an automatic Claude Code review against [CLAUDE.md](CLAUDE.md) (comments only; see [DECISIONS.md](docs/DECISIONS.md)).`
- Extend the test file with a group `DECISIONS.md` asserting the 2026-10-22 heading precedes the 2026-10-20 heading, and the text contains `claude-sonnet-5-5`, `CLAUDE_CODE_OAUTH_TOKEN`, `Never merge without Phil's ship request.`

Commit: `docs(KIN-90): record Claude review decision`.
