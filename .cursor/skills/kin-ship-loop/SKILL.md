---
name: kin-ship-loop
description: >-
  Kindling ship ritual for KIN Jira items: transition In Progress, choose
  /tdd or /subagent-driven-development per Approach rule, confirm follow-up
  Jira items with the user, push/open PR, squash-merge to main when asked, mark
  Done, delete the SDD plan. Use when starting or finishing a KIN-* ticket,
  opening/merging a feature PR, closing an epic after children are Done, or
  when the user says ship / merge the PR / close the ticket.
---

# KIN ship loop

Codifies how Kindling work moves through **Jira ↔ git ↔ GitHub**. Does not replace product invariants in `AGENTS.md` or Atlassian connection details in `.cursor/rules/jira-kin.mdc`.

**Companion skills / rules**

| Piece | Role |
|-------|------|
| `/tdd` | Focused red → green build (see Approach) |
| `/subagent-driven-development` | Multi-task build + review loop on a feat branch |
| `/fix-ci` | Diagnose and fix failing PR checks (CI-green path) |
| `ci-watcher` agent | Watch PR checks; report pass/fail + failure links |
| `/get-pr-comments` | Summarize review feedback on the active PR |
| `.cursor/rules/jira-kin.mdc` | Always `project = KIN` + `cloudId` |
| `.cursor/rules/kin-roadmap.mdc` | Read `docs/ROADMAP.md` before choosing what's next |
| `.cursor/rules/no-subagent-timers.mdc` | End turn on background Tasks; no timer waits |
| User git / `gh pr` rules | Commit/PR formatting when those steps run |

This skill stays the **only** entry point for shipping work. `/fix-ci` and `ci-watcher` are helpers invoked from the CI-green step below — do not treat them as alternate ship rituals.

## When to use

- User names a **KIN-*** item to implement (often with `/subagent-driven-development`)
- User asks to **open / merge a PR** for that work
- User asks to **close / Done** a story or epic after ship
- Controller would otherwise improvise Jira status or merge steps

## Hard stops (ask first)

Same spirit as SDD: do **not** push to a shared branch, open a PR, or merge to `main` unless the user asked (or an explicit standing instruction in the same turn). Marking Jira **Done** after a successful merge the user requested is part of this skill.

**Also ask first:** creating new KIN issues from review leftovers — propose, wait for confirm, then file (see § Follow-up Jira gate).

## Atlassian defaults

- MCP: `user-Atlassian-MCP-Server` (or project Atlassian MCP / `plugin-atlassian-atlassian`)
- Site: `https://informedcrew.atlassian.net`
- **cloudId:** `ebcd227d-1f6d-4a54-a6d7-cfe70e377a50` — pass on every call
- Project: **KIN** only
- Common transitions (team-managed): **In Progress** `id=21`, **Done** `id=41` — if a transition fails, call `getTransitionsForJiraIssue` and use the matching id

## Loop

```
gate ticket ready
  → In Progress
  → plan + feat branch + /tdd or /subagent-driven-development
  → follow-up Jira gate (propose → user confirms → file or none)
  → (user) push + PR
  → (user) squash-merge + delete branch
  → Done
  → delete SDD plan from main
  → (optional) epic Done when all children Done
```

### 1. Start work on a KIN story

0. If the user did not name a key, pick from [docs/ROADMAP.md](../../docs/ROADMAP.md) (not from open To Do alone).
1. Fetch the issue (`searchJiraIssuesUsingJql` / `getJiraIssue`) — confirm summary, acceptance, parent epic.
2. Transition to **In Progress** (`transitionJiraIssue` with transition id `21`, or looked-up equivalent).
3. Sync `main`, create `feat/kin-<N>-…` (never implement on `main` without explicit consent).
4. **Approach** — before building, choose per ticket and state `ticket → approach → one-line reason`:
   - Use `/tdd` when the ticket touches one module or seam, adds no new public interfaces or dependencies, and fits in about 3 tasks or fewer.
   - Otherwise use `/subagent-driven-development`.
   - In a batch, choose per ticket; mixed batches are fine.
   - An explicit `Approach:` line in the prompt always overrides this rule.
5. If using SDD: write/commit the SDD plan under `.cursor/plans/`; run `scripts/sdd-workspace` + ledger.
6. Execute the chosen approach until final review is clean. Obey **no-subagent-timers**.

### 2. Follow-up Jira gate (before ship)

After SDD final review is clean (or a focused build is ready to ship), **before** push/PR/merge — and again when presenting finish options if anything new appeared:

1. Triage leftovers that must not die with the branch:
   - Final-review Critical/Important items parked or deferred as out-of-scope for this PR
   - Deferred minors that need product tracking (e.g. Hive recovery / format pins like KIN-67/68)
   - Mid-epic discoveries that should become additional KIN items
   - Infra / process / TestFlight-blocking gaps found while shipping
2. Present a short list: proposed issue type (Bug / Task / Story / Feature), parent epic (stay on the active vertical-slice / phase epic; do not open polish/ship epics KIN-7–9 / KIN-12 until Phases 1–2 are substantially complete unless the user reorders), one-line summary, and why — or explicitly **None**.
3. **Do not create issues until the user confirms** which items (all / some / none).
4. After confirmation: create in **KIN** only, link **Relates** to the shipped key, update [docs/ROADMAP.md](../../docs/ROADMAP.md) (and `AGENTS.md` / kin roadmap pointers when Current next changes). Prefer committing those docs on the feat branch before PR; if discovered after merge, include them in the plan-delete cleanup commit on `main`.

Skipping the *ask* is the defect. “None” after an honest triage is success.

### Ticket description shape (when creating KIN issues)

Use plain language. Prefer this shape (keep it short):

```
## Summary
<2–3 sentences: context + goal>

## Size
S | M | L

## Acceptance criteria
- [ ] …

## Edge cases / constraints
- …
```

Focus on why/what, not implementation. Do not invent architecture in the ticket body.

### 3. Ship to GitHub (only when asked)

1. Ensure working tree is clean of secrets (never commit Firebase private keys, `.env`, service-account JSON, or other credentials).
2. `git push -u origin HEAD`.
3. `gh pr create` with:
   - Title: a Conventional Commit referencing KIN-N (`feat(KIN-N): …`, `fix(KIN-N): …`). The squash title decides the release bump ([CONTRIBUTING.md](../../../CONTRIBUTING.md#squash-merges-and-semantic-release)).
   - Body: Summary + Test plan + `Closes KIN-N` when the PR fully completes the story
4. When the user asks to **merge**, gate on CI first:
   1. **CI green** — invoke `/fix-ci` and/or the `ci-watcher` agent (do not improvise a parallel check ritual). Required check: **KIN analyze & test (Flutter)** must be present and passing.
   2. **Link the green run before ticking CI** — from `gh pr checks` / `gh run view`, record the passing GitHub Actions run URL in the ship notes (and the PR body test-plan CI item). Do **not** mark the CI test-plan box until that green run link is present.
   3. Red, pending, or missing CI: **do not merge**, not even when asked. Report the failing step, fix via `/fix-ci`, and re-run. No `--admin`, no override.
   4. Only when green and linked: `gh pr merge <n> --squash --delete-branch` with a conventional squash title.
5. `git checkout main && git pull --ff-only origin main`
6. The Release workflow tags and publishes a GitHub Release if the squash title is `feat`/`fix`/`perf`. A release is not a store build or a Firebase deploy (see CONTRIBUTING.md § Release ≠ deploy).

### 4. Close the Jira item

1. Transition the story to **Done** (`id=41` or looked-up).
2. Delete the SDD plan file from `main` (`.cursor/plans/kin-….plan.md`), commit + push that cleanup.
3. If the user asks to close a **parent epic**: verify children are Done (JQL), then Done the epic.

### 5. Controllers must not skip

| Step | Skip? |
|------|--------|
| In Progress at start of build | No |
| Follow-up Jira gate ask (propose or None) | No |
| Create follow-ups without user confirm | Yes — stop and ask |
| Done after user-requested merge | No |
| Push/PR/merge without user ask | Yes — stop and ask |
| CI green via `/fix-ci` / `ci-watcher`; green run linked before ticking CI; merge with red/pending/missing | Yes — never merge |
| Plan delete after merge | No (unless user says keep it) |

## Examples

**User:** “Do KIN-12 via /subagent-driven-development”  
→ In Progress → plan/branch → SDD → follow-up Jira gate → stop at finish options (do not merge until asked).

**User:** “Merge the PR to main”  
→ (if gate not done yet, run it first) → squash-merge → pull main → Done on the KIN key → remove SDD plan → push cleanup.

**User:** “Close KIN-5”  
→ confirm children Done → Done on epic.
