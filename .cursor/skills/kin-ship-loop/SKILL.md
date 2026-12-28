---
name: kin-ship-loop
description: >-
  Kaiomen ship ritual for KIN Jira items: transition In Progress, choose
  /tdd or /subagent-driven-development per Approach rule, confirm follow-up
  Jira items with the user, add a dated docs/WHATS_NEW.md entry (or write
  **No user-visible change.**), push/open PR, wait for automatic
  Claude Code review and resolve its findings, merge to main only on Phil's
  ship request, mark Done, delete the SDD plan. Covers multi-ticket PRs and
  DECISIONS/VISION sync. Use when starting or finishing a KIN-* ticket,
  opening/merging a feature PR, closing an epic after children are Done, or
  when the user says ship / merge the PR / close the ticket.
---

# KIN ship loop

Codifies how Kaiomen work moves through **Jira ↔ git ↔ GitHub**. Does not replace product invariants in `AGENTS.md` or Atlassian connection details in `.cursor/rules/jira-kin.mdc`.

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

Same spirit as SDD: do **not** push to a shared branch or open a PR unless the user asked (or an explicit standing instruction in the same turn). **Never merge without Phil's ship request.** Marking Jira **Done** after a successful merge Phil requested is part of this skill.

**Also ask first:** creating new KIN issues from review leftovers — propose, wait for confirm, then file (see § Follow-up Jira gate).

## Builder tag and split

**Cursor (now Grok Build) is paused** (Phil, 2026-12-27). Claude builds most things for now. Cursor comes back once a Grok upgrade can develop at Claude's level, and Phil says when. Until then:

- The builder is Claude. A `builder-cursor` label or a "Cursor" line on a ticket does not hold it back.
- Claude sessions may edit `.github/workflows` when Phil asks or the ticket he approved says so. The `@claude` issue builder and the overnight build may not, unless Phil makes an exception.

When Cursor is back, these apply again:

- Every KIN ticket names one builder before work starts: **Cursor** or **Claude**.
- A batch includes a split proposal: which keys go to which builder. Wait for Phil before starting another builder's keys.
- Do not put another builder's ticket in this pull request.

## Claude branches and the docs catch-up

**Stale branch.** When a Claude pull request is behind `origin/main` and needs it, or conflicts with it, a Claude session:

1. Merges `origin/main` into the branch. No rebase and no force-push; the squash merge flattens it.
2. Keeps every [docs/WHATS_NEW.md](../../../docs/WHATS_NEW.md) entry from both sides.
3. Changes no behavior beyond what the conflict needs, and runs the tests.
4. Pushes normally, and points the pull request's CI link at the run on the new head.

The `@claude` issue builder cannot fetch or merge, so do not mention @claude for this. While Cursor is paused, this replaces its rebase step ([KIN-135](https://informedcrew.atlassian.net/browse/KIN-135), DECISIONS 2026-11-15).

**Docs.** Claude TDD pull requests update [docs/WHATS_NEW.md](../../../docs/WHATS_NEW.md) themselves. They leave [docs/ROADMAP.md](../../../docs/ROADMAP.md), [docs/DECISIONS.md](../../../docs/DECISIONS.md), [docs/VISION.md](../../../docs/VISION.md), and the repo skills for a separate docs catch-up pull request. While Cursor is paused, a Claude session writes the catch-up when Phil asks for it. It is one Conventional Commit whose scope lists the keys that left edits for it, and it does not edit What's New again. Repo skills stay the source of truth over `.cursor/rules/`.

## Merge gate (KIN-119)

Builders never merge. A builder opens the pull request and stops. Merge only when Phil says "ship it" and the required checks are green. GitHub does not enforce this today: the "main requires CI" ruleset exists but is off until releases have a deploy key ([CONTRIBUTING.md](../../../CONTRIBUTING.md), "Required CI on `main`"). The builder checks CI, the test plan, and the acceptance criteria, and brings Phil the link. Every pull request merges with `gh pr merge <n> --squash --delete-branch`.

## Atlassian defaults

- MCP: project server `Atlassian-MCP-Server` in `.cursor/mcp.json`, URL `https://mcp.atlassian.com/v2/mcp`. Cursor may list that project server under a prefixed name. A user-level Atlassian MCP v2 server is the alternative when the session lists one; do not hardcode a user-specific prefix. Use whichever the session lists; both reach the same site. After editing `.cursor/mcp.json`, reload MCP and re-auth if tools show `needsAuth`. Atlassian retires the v1 endpoint (`https://mcp.atlassian.com/v1/sse` and `/v1/mcp`) on 2027-03-01.
- Site: `https://informedcrew.atlassian.net`
- **cloudId:** `ebcd227d-1f6d-4a54-a6d7-cfe70e377a50` — pass on every call
- Project: **KIN** only
- Common transitions (team-managed): **In Progress** `transitionId` `"21"`, **Done** `transitionId` `"41"`. `transitionJiraIssue` takes `transitionId` or `transitionName`. It does not take a nested transition object. If a call fails, call `listJiraIssueTransitions` and pass the matching `transitionId` or `transitionName`.
- Reads: `searchJiraIssuesUsingJql` and `getJiraIssue` default to a compact view and omit comments. When the ticket's discussion matters, pass `fields` including `"comment"` on the search, or `view: "evidence"` for decision-relevant issue fields, and call `listJiraIssueComments` for the full thread. Search truncates comment bodies. On this v2 server, `getJiraIssue` reports a comment count and does not return the thread. Rich text is markdown or html (`responseContentFormat` / `contentFormat`), not Atlassian Document Format.
- Writes: comments go through `addOrEditJiraIssueComment` (markdown or html). Issue-to-issue links go through `createJiraIssueLink` (for example link type `Relates`).

## Loop

```
gate ticket ready
  → In Progress
  → plan + feat branch + /tdd or /subagent-driven-development
  → follow-up Jira gate (propose → user confirms → file or none)
  → dated docs/WHATS_NEW.md entry on the feat branch (or **No user-visible change.**)
  → (user) push + open PR
  → automatic Claude Code review
  → resolve findings (re-review runs on push)
  → Phil's ship request ("ship it", checks green)
  → merge with CI green + delete branch
  → Done
  → delete SDD plan from main
  → (optional) epic Done when all children Done
```

### 1. Start work on a KIN story

0. If the user did not name a key, pick from [docs/ROADMAP.md](../../../docs/ROADMAP.md) (not from open To Do alone).
1. Fetch the issue (`searchJiraIssuesUsingJql` / `getJiraIssue`) — confirm summary, acceptance, parent epic. Both default to a compact view with no comments. When comments are part of the spec, pass `fields` including `"comment"` (or `view: "evidence"`) and call `listJiraIssueComments` for the full thread. Search truncates bodies. Rich text comes back as markdown or html, not Atlassian Document Format.
2. Transition to **In Progress** (`transitionJiraIssue` with `transitionId` `"21"` or `transitionName`). If that does not match, call `listJiraIssueTransitions` and pass the matching `transitionId` or `transitionName`.
3. Sync `main`, create `feat/kin-<N>-…` (never implement on `main` without explicit consent).
4. **Approach** — before building, choose per ticket and state `ticket → approach → one-line reason`:
   - Use `/tdd` when the ticket touches one module or seam, adds no new public interfaces or dependencies, and fits in about 3 tasks or fewer.
   - Otherwise use `/subagent-driven-development`.
   - In a batch, choose per ticket; mixed batches are fine.
   - An explicit `Approach:` line in the prompt always overrides this rule.
5. If using SDD: write/commit the SDD plan under `.cursor/plans/`; run `scripts/sdd-workspace` + ledger.
6. Execute the chosen approach until final review is clean. Obey **no-subagent-timers**.
7. **What's new** (required, same branch as the code, before push). Add one dated entry to [docs/WHATS_NEW.md](../../../docs/WHATS_NEW.md) for what changed for a Kaiomen reader, or write **No user-visible change.** Plain words: no commit types, ticket jargon, or code names. Newest first. The heading is `## YYYY-MM-DD` (date only, one per PR), then an optional one-line lead and short bullets. Every ship-loop PR that changes the product adds an entry in the file. An internal-only pull request writes **No user-visible change.** in that file. A Claude TDD pull request writes the entry itself. A docs catch-up does not edit the file. It states **No user-visible change.** in the pull request body, because the Claude pull requests already wrote the reader notes. Leave `CHANGELOG.md` and the release config alone. Do not hand-edit `CHANGELOG.md` to mirror these notes.

### 2. Follow-up Jira gate (before ship)

After SDD final review is clean (or a focused build is ready to ship), **before** push/PR/merge — and again when presenting finish options if anything new appeared:

1. Triage leftovers that must not die with the branch:
   - Final-review Critical/Important items parked or deferred as out-of-scope for this PR
   - Deferred minors that need product tracking (e.g. Hive recovery / format pins like KIN-67/68)
   - Mid-epic discoveries that should become additional KIN items
   - Infra / process / TestFlight-blocking gaps found while shipping
2. Present a short list: proposed issue type (Bug / Task / Story / Feature), parent epic (stay on the active vertical-slice / phase epic; do not open polish/ship epics KIN-7–9 / KIN-12 until Phases 1–2 are substantially complete unless the user reorders), one-line summary, and why — or explicitly **None**.
3. **Do not create issues until the user confirms** which items (all / some / none).
4. After confirmation: create in **KIN** only, link **Relates** to the shipped key with `createJiraIssueLink`, update [docs/ROADMAP.md](../../../docs/ROADMAP.md) (and `AGENTS.md` / kin roadmap pointers when Current next changes). Prefer committing those docs on the feat branch before PR; if discovered after merge, include them in the plan-delete cleanup commit on `main`. On a Claude TDD pull request, leave the roadmap, decisions, vision, and skills for the docs catch-up, once per wave.
5. **Decisions sync:** if the work makes or changes a product or engineering decision (platform, CI policy, review process, scope), add or update the entry in [docs/DECISIONS.md](../../../docs/DECISIONS.md) in the same PR. Update [docs/VISION.md](../../../docs/VISION.md) only when the decision changes product direction. Jira stays the status source of truth; if ROADMAP and Jira disagree, Jira wins and ROADMAP is fixed in the same PR. On a Claude TDD pull request, leave the roadmap, decisions, vision, and skills for the docs catch-up, once per wave.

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
2. Confirm [docs/WHATS_NEW.md](../../../docs/WHATS_NEW.md) has a new dated entry on this branch for the reader-visible change, or states **No user-visible change.** It is written in step 7, on the same branch as the code, before push. A docs catch-up pull request leaves that file as the Claude TDD pull requests wrote it. Leave `CHANGELOG.md` and the release config alone.
3. `git push -u origin HEAD`.
4. `gh pr create` with:
   - Title: a Conventional Commit referencing KIN-N (`feat(KIN-N): …`, `fix(KIN-N): …`). The squash title decides the release bump ([CONTRIBUTING.md](../../../CONTRIBUTING.md#squash-merges-and-semantic-release)).
   - Body: Summary + Test plan + `Closes KIN-N` when the PR fully completes the story
   - Test plan includes:
     - [ ] docs/WHATS_NEW.md has a new entry for the reader-visible change, or states **No user-visible change.**
5. Opening the PR starts **automatic Claude Code review** (`.github/workflows/claude-review.yml`, against the "When reviewing a PR" section of `CLAUDE.md`). It posts findings as PR comments and never approves, merges, pushes, or commits. Draft PRs are skipped; each push (`synchronize`) re-runs it. A PR that changes the workflow file itself is not reviewed until that change is on `main`.
6. After opening the PR, let the Claude Code review run and resolve its findings before calling the PR ready; never merge. Fix what is right, push, and let the review re-run; reply on findings you decline with the reason. Merging happens only on Phil's explicit ship request (next step).
7. **Builders never merge.** Never merge without Phil's ship request. That request is Phil's words "ship it" with the required checks green (see Merge gate). When Phil says "ship it", gate on CI first:
   1. **CI green** — invoke `/fix-ci` and/or the `ci-watcher` agent (do not improvise a parallel check ritual). Required check: **KIN analyze & test (Flutter)** must be present and passing.
   2. **Link the green run before ticking CI** — from `gh pr checks` / `gh run view`, record the passing GitHub Actions run URL in the ship notes (and the PR body test-plan CI item). Do **not** mark the CI test-plan box until that green run link is present.
   3. Red, pending, or missing CI: **do not merge**, not even when asked. Report the failing step, fix via `/fix-ci`, and re-run. No `--admin`, no override.
   4. Only when green and linked: merge with `gh pr merge <n> --squash --delete-branch`. Multi-ticket branches still use one commit per ticket on the branch; the squash title names every KIN key.
8. `git checkout main && git pull --ff-only origin main`
9. The **Semantic Release** job in `.github/workflows/ci.yml` tags and publishes a GitHub Release if a commit subject landing on `main` is `feat`/`fix`/`perf`. While `PRODUCTION_DEPLOY` is `true`, that also deploys the web app to production. A release is not a store build or a Firebase deploy (see CONTRIBUTING.md § Release ≠ deploy).

### Multi-ticket PRs

When one PR ships several KIN tickets (a batch the user named together):

- **Commits:** exactly one commit per ticket, each a Conventional Commit with its own key (`docs(KIN-76): …`, `ci(KIN-82): …`). Squash SDD task commits per ticket before pushing.
- **Title:** a Conventional Commit that names every KIN key, e.g. `docs(KIN-76, KIN-82, KIN-88): …`. Use the highest-bump type among the commits.
- **Body:** one Summary section per ticket with its Approach line, one Test plan that includes `- [ ] docs/WHATS_NEW.md has a new entry for the reader-visible change, or states **No user-visible change.**`, and a `Closes KIN-N` line per completed ticket.
- **Merge** (on Phil's ship request, CI green): `gh pr merge <n> --squash --delete-branch`. The squash title names every KIN key and carries the release bump semantic-release reads.
- **Jira:** In Progress on every key at start (`transitionJiraIssue` with `transitionId` `"21"`); after merge, Done on every key (`transitionId` `"41"`) and one PR-link comment per key (`addOrEditJiraIssueComment`).

### 4. Close the Jira item

1. Transition the story to **Done** (`transitionJiraIssue` with `transitionId` `"41"` or `transitionName`, or the id from `listJiraIssueTransitions`).
2. Delete the SDD plan file from `main` (`.cursor/plans/kin-….plan.md`), commit + push that cleanup.
3. If the user asks to close a **parent epic**: verify children are Done (JQL), then Done the epic.

### 5. Controllers must not skip

| Step | Skip? |
|------|--------|
| In Progress at start of build | No |
| Follow-up Jira gate ask (propose or None) | No |
| `docs/WHATS_NEW.md` entry on the same branch before push, or **No user-visible change.** A docs catch-up does not edit it again | No |
| Hand-edit CHANGELOG.md for the reader-facing note | Yes — leave it to semantic-release |
| Create follow-ups without user confirm | Yes — stop and ask |
| Done after the merge Phil requested | No |
| Resolve Claude Code review findings before calling the PR ready | No |
| Push/PR without user ask | Yes — stop and ask |
| Merge without Phil's ship request | Yes — builders never merge |
| Merge without Phil's "ship it" and green checks | Yes — builders never merge |
| Start another builder's keys without a split Phil accepted (when Cursor is back) | Yes — stop |
| CI green via `/fix-ci` / `ci-watcher`; green run linked before ticking CI; merge with red/pending/missing | Yes — never merge |
| Plan delete after merge | No (unless user says keep it) |

## Examples

**User:** “Do KIN-12 via /subagent-driven-development”  
→ In Progress → plan/branch → SDD → follow-up Jira gate → `docs/WHATS_NEW.md` (or **No user-visible change.**) → (when asked) open PR → resolve Claude Code review findings → stop; do not merge.

**Phil:** “ship it”  
→ (if gate not done yet, run it first) → CI green and linked → `gh pr merge <n> --squash --delete-branch` → pull main → Done on each KIN key → remove SDD plan → push cleanup.

**User:** “Close KIN-5”  
→ confirm children Done → Done on epic.
