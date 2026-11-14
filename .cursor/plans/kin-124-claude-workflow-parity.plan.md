# KIN-124 — Claude workflow parity with informed-news

**Ticket:** [KIN-124](https://informedcrew.atlassian.net/browse/KIN-124) (Task, epic KIN-75). Status In Progress. Do not touch KIN-119.

**Approach:** SDD. Builder: Cursor. One Conventional Commit on the branch before push: `ci(KIN-124): Claude workflow parity with informed-news and a PR-title check`. Task commits may land during SDD; squash them to that one subject before push.

**Spec:** Jira KIN-124 plus Phil's accepted grill (2026-11-14): drop `issues: assigned` and draft guards; Node PR-title script; review does not run on `edited`.

## Global constraints

- No secrets. Never read, print, or echo `CLAUDE_CODE_OAUTH_TOKEN`, `VERCEL_*`, or any secret value. Workflows keep `${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}` by name only.
- Do not change GitHub repo settings, rulesets, or branch protection.
- Do not edit `CHANGELOG.md` or release config.
- `allowed_bots` is exactly `cursor[bot],claude[bot],github-actions[bot]`. Never `*`.
- Review model pinned once: `claude-opus-5-5`. Build model stays `claude-sonnet-5-5`. Flutter pin stays 3.44.5 via the same `subosito/flutter-action` as `ci.yml`.
- Review workflow permissions: `contents: read`, `pull-requests: write`, `id-token: write`. No `issues: write`. `additional_permissions` uses API underscores: `contents: read`, `pull_requests: write`, `issues: read`.
- Review keeps `timeout-minutes: 15`, cancel-in-progress concurrency, draft skip, and triggers `opened, synchronize, reopened, ready_for_review` only. No `edited`.
- Build: issues `opened` only; add `pull_request_review` `[submitted]`; association `OWNER`, `MEMBER`, `COLLABORATOR`; no draft guard; `actions: read` on workflow permissions, job permissions, and `additional_permissions`.
- Follow-up pushes allowed only as `git push origin HEAD` and `git push -u origin HEAD`. Disallow bare `git push` as `Bash(git push)` (exact, no `:*`, so the two allowed pushes still match). Disallow the force / `+main` / `HEAD:main` / `refs/heads/main` / `--delete` variants. Keep the existing Flutter bans (`npm`, `npx`, `curl`, `flutter pub add`, `flutter pub upgrade`, `flutter build web`, `gh secret`). Add `wget` and `gh issue create`.
- PR title check: job name exactly `PR title`. Title only via env `PR_TITLE`. Never interpolate the title into `run:`. Checkout `actions/checkout@v7` (kindling's pin; informed-news uses v4). Node 22. Script is a port of informed-news `scripts/check-pr-title.mjs` with `KIN` instead of `NEWS`.
- Keyless types `docs`, `chore`, `ci`, `test`, `style`, `build` may omit a key. `feat`, `fix`, `perf`, `refactor`, `revert`, and any breaking `!` must list only KIN keys in the scope. Keys in the subject fail. A scope that contains a key and anything else fails.
- Historical DECISIONS sentences that say "Cursor pull requests rebase" stay, so `test/repo/merge_gate_test.dart` still finds them. The new 2026-11-13 entry supersedes that split with squash-only. Update the live instructions (CLAUDE.md ship-loop line, CONTRIBUTING.md, kin-ship-loop skill) and `test/repo/kin_ship_loop_skill_test.dart`.
- VISION.md is unchanged. Say so in the decision. Do not edit it.
- `docs/WHATS_NEW.md`: new heading `## 2026-11-14` with `**No user-visible change.**`
- Job-level `permissions:` on `claude.yml` `build` must remain. `merge_gate_test.dart` matches `    permissions:` inside the build job. Add `actions: read` there; do not remove the block.
- While iterating, run the focused test. Do not run the full suite until the last task.

## Task 1: Opus two-pass review workflow

Files: `.github/workflows/claude-review.yml`, `test/repo/claude_review_workflow_test.dart`.

Replace the workflow with this file exactly:

```yaml
name: Claude Review

# Automatic review on pull_request is this file's review job only.
# An @claude mention does not start a job here. .github/workflows/claude.yml
# job build (name claude-build) owns every @claude mention.

on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]

# contents: read and pull-requests: write are the job's GitHub token permissions.
# pull-requests: write is for comments only. Issue writes are not granted.
# id-token: write stays because the action's default GitHub App token path
# requires it. contents stays read, so a push with the job token cannot land.
# The action's OIDC app token defaults to contents, pull requests, and issues
# write unless additional_permissions overrides those keys. The review step
# sets that override.
permissions:
  contents: read
  pull-requests: write
  id-token: write

jobs:
  review:
    name: claude-review
    if: github.event_name == 'pull_request' && github.event.pull_request.draft == false
    runs-on: ubuntu-latest
    timeout-minutes: 15
    concurrency:
      group: claude-review-${{ github.event.pull_request.number }}
      cancel-in-progress: true
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 1

      - uses: anthropics/claude-code-action@v1
        with:
          claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
          # Action docs: comma-separated bot usernames, e.g. dependabot[bot].
          # Only this automatic review job. cursor[bot] reviews Cursor agent
          # PRs. claude[bot] reviews pull requests the builder opens.
          # github-actions[bot] is the actor on a Claude build follow-up push.
          # Never "*". @claude mentions are not a trigger on this workflow.
          allowed_bots: "cursor[bot],claude[bot],github-actions[bot]"
          # Overrides the action's app-token defaults. Underscore keys match
          # the GitHub token API. issues: read lets `gh issue view` read the
          # linked issue body.
          additional_permissions: |
            contents: read
            pull_requests: write
            issues: read
          prompt: |
            REPO: ${{ github.repository }}
            PR NUMBER: ${{ github.event.pull_request.number }}

            This is an automatic pull request review. You have no Jira access.
            Do two passes, in this order.

            Pass 1. Read the acceptance criteria in this pull request's body and
            in the linked GitHub issue body (`gh pr view` and `gh issue view`).
            Review the diff against those acceptance criteria. If neither body
            states acceptance criteria, say so in the summary comment and do not invent criteria.

            Pass 2. Read CLAUDE.md and check this pull request against its
            "When reviewing a PR" section: title and KIN keys, TDD/SDD fit,
            test plan ticked with evidence, spec and WHATS_NEW, and the rest
            of that checklist.

            Post findings from both passes as pull request comments only: a
            summary with `gh pr comment`, and inline comments for specific lines.

            Do not edit files. Do not commit. Do not push. Do not approve.
            Do not merge. Do not run `gh pr review`, `gh pr merge`, `gh pr edit`,
            or `git push`.
          claude_args: |
            --model claude-opus-5-5
            --allowedTools "Read,mcp__github_inline_comment__create_inline_comment,Bash(gh pr comment:*),Bash(gh pr diff:*),Bash(gh pr view:*),Bash(gh issue view:*)"
            --disallowedTools "Edit,Write,NotebookEdit,Bash(git add),Bash(git add:*),Bash(git commit),Bash(git commit:*),Bash(git push),Bash(git push:*),Bash(gh pr merge:*),Bash(gh pr review:*),Bash(gh pr edit),Bash(gh pr edit:*),Bash(gh issue comment:*),Bash(gh issue create:*)"
```

Update `test/repo/claude_review_workflow_test.dart` so it asserts this contract:

- `allowed_bots` value splits to exactly `claude[bot]`, `cursor[bot]`, `github-actions[bot]` (sorted compare is fine) and that value contains no `*`.
- `--model claude-opus-5-5` appears once. `claude-sonnet-5-5` does not appear in this file.
- Triggers stay `opened, synchronize, reopened, ready_for_review`. The types line does not contain `edited`. Still no `issue_comment`, `pull_request_review_comment`, or `issues:` trigger.
- Draft skip `if` unchanged.
- Allowed tools line equals `--allowedTools "Read,mcp__github_inline_comment__create_inline_comment,Bash(gh pr comment:*),Bash(gh pr diff:*),Bash(gh pr view:*),Bash(gh issue view:*)"` exactly once.
- Disallowed tools line equals the `--disallowedTools` line in the workflow above exactly once.
- Permissions contain `contents: read`, `pull-requests: write`, `id-token: write`. Do not contain `issues: write` or `contents: write`.
- `additional_permissions` block contains `contents: read`, `pull_requests: write`, `issues: read`.
- Prompt contains `Pass 1`, `Pass 2`, `do not invent criteria`, `When reviewing a PR`, and `gh pr comment`.
- Timeout 15 and cancel-in-progress concurrency unchanged (existing test).
- OAuth token auth only, no `anthropic_api_key` (existing test).
- CLAUDE.md / DECISIONS.md group at the bottom of this file stays as it is. Do not edit those docs in this task.

TDD: update the test first, confirm it fails, then write the workflow, confirm the file's tests pass:

`flutter test test/repo/claude_review_workflow_test.dart`

Commit: `test(KIN-124): pin the Opus two-pass review workflow`

## Task 2: Sonnet build workflow parity

Files: `.github/workflows/claude.yml`, `test/repo/claude_builder_workflow_test.dart`, `test/repo/claude_builder_job_test.dart`.

Keep Flutter setup (`subosito/flutter-action`, version from `ci.yml`, `flutter pub get` before the action), `track_progress: true`, `--max-turns 100`, `--model claude-sonnet-5-5`, timeout 30, concurrency group and `cancel-in-progress: false`.

Replace triggers, permissions, `if`, prompt, and `claude_args`. Resulting file:

```yaml
name: Claude

# @claude mentions start this workflow's build job only.
# claude-review.yml listens to pull_request and runs the automatic review.
# It does not listen to issues, issue_comment, pull_request_review, or
# pull_request_review_comment.
# One mention starts one run: this file has one job, and that job's
# concurrency group is the issue or pull request number.
# The job installs the same Flutter pin as ci.yml, then opens the pull
# request with the Claude app token so the author is claude[bot].
# Issues fire on opened only. There is no draft guard.

on:
  issues:
    types: [opened]
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]
  pull_request_review:
    types: [submitted]

permissions:
  contents: write
  pull-requests: write
  issues: write
  id-token: write
  actions: read

jobs:
  build:
    name: claude-build
    if: |
      (
        github.event_name == 'issues' &&
        github.event.action == 'opened' &&
        contains(github.event.issue.body, '@claude') &&
        contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.issue.author_association)
      ) || (
        github.event_name == 'issue_comment' &&
        contains(github.event.comment.body, '@claude') &&
        contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.comment.author_association)
      ) || (
        github.event_name == 'pull_request_review_comment' &&
        contains(github.event.comment.body, '@claude') &&
        contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.comment.author_association)
      ) || (
        github.event_name == 'pull_request_review' &&
        contains(github.event.review.body, '@claude') &&
        contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.review.author_association)
      )
    runs-on: ubuntu-latest
    timeout-minutes: 30
    permissions:
      contents: write
      pull-requests: write
      issues: write
      id-token: write
      actions: read
    concurrency:
      group: claude-build-${{ github.event.issue.number || github.event.pull_request.number }}
      cancel-in-progress: false
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 1

      - uses: subosito/flutter-action@v2.23.0
        with:
          channel: stable
          flutter-version: 3.44.5
          cache: true

      - name: Install packages
        run: flutter pub get

      - uses: anthropics/claude-code-action@v1
        with:
          claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
          additional_permissions: |
            actions: read
          # Keep tag mode when prompt is set. Tag mode creates the branch and
          # commits as claude[bot] with the app token. Do not pass github_token
          # or a personal token. A prompt without track_progress switches an
          # issue to agent mode, which does not create that branch.
          track_progress: true
          prompt: |
            The steps above that say to post a "Create a PR" compare link are wrong for this repo.
            After the branch is pushed, open the pull request yourself. Run `gh pr create`.
            Do not post a compare link. Do not ask a person to open the pull request.
            Do not pass a personal access token or GITHUB_TOKEN. The action app token is already
            the credential. The pull request author stays claude[bot].
            Follow-up commits on this branch: run `git add`, `git commit`, then `git push origin HEAD` or `git push -u origin HEAD`.
            Do not run a bare `git push`. Do not add flags. Never push to main. Never force-push. Never delete a remote branch.
            `gh pr edit` may change only this pull request's title and body.
            Never merge, approve, or enable auto-merge.
            Read CLAUDE.md and follow "When building from an issue".
            Do not read, print, or send any secret, including VERCEL_AUTOMATION_BYPASS_SECRET.
            Do not run flutter build web. CI does that.
          claude_args: |
            --model claude-sonnet-5-5
            --max-turns 100
            --append-system-prompt "open a PR, never merge, follow CLAUDE.md. After the branch is pushed, Run `gh pr create`. Do not post a compare link. The author stays claude[bot]. Do not pass a personal access token. Follow-up commits on this branch use git add, git commit, then git push origin HEAD or git push -u origin HEAD, with no flags. Do not run a bare git push. Never push main, never force-push, and never delete a remote branch. gh pr edit may change only this pull request title and body."
            --allowedTools "Read,Edit,Write,Glob,Grep,Bash(flutter analyze:*),Bash(flutter analyze),Bash(flutter test:*),Bash(flutter test),Bash(gh pr create:*),Bash(gh pr edit),Bash(gh pr edit:*),Bash(gh pr view:*),Bash(gh pr comment:*),Bash(gh pr checks:*),Bash(gh pr diff:*),Bash(gh issue view:*),Bash(gh issue comment:*),Bash(gh run view:*),Bash(gh run list:*),Bash(git add),Bash(git add:*),Bash(git commit),Bash(git commit:*),Bash(git push origin HEAD),Bash(git push -u origin HEAD),Bash(git status:*),Bash(git diff:*),Bash(git log:*),Bash(git show:*)"
            --disallowedTools "Bash(git push),Bash(git push origin main),Bash(git push origin main:*),Bash(git push -u origin main),Bash(git push -u origin main:*),Bash(git push origin HEAD:main),Bash(git push origin HEAD:main:*),Bash(git push --force),Bash(git push --force:*),Bash(git push -f),Bash(git push -f:*),Bash(git push --force-with-lease),Bash(git push --force-with-lease:*),Bash(git push origin --force),Bash(git push origin --force:*),Bash(git push origin -f),Bash(git push origin -f:*),Bash(git push origin +main),Bash(git push origin +main:*),Bash(git push origin HEAD:refs/heads/main),Bash(git push origin HEAD:refs/heads/main:*),Bash(git push origin HEAD --force),Bash(git push origin HEAD --force:*),Bash(git push -u origin HEAD --force),Bash(git push -u origin HEAD --force:*),Bash(git push --delete),Bash(git push --delete:*),Bash(gh pr merge:*),Bash(gh pr review:*),Bash(gh issue create:*),Bash(curl:*),Bash(wget:*),Bash(npx:*),Bash(npm:*),Bash(flutter pub add:*),Bash(flutter pub upgrade:*),Bash(flutter build web:*),Bash(flutter build web),Bash(gh secret:*)"
```

The Flutter action ref and version must still match `ci.yml`. If `ci.yml` differs from `@v2.23.0` / `3.44.5`, copy `ci.yml`, do not invent a pin.

Tests:

- `claude_builder_workflow_test.dart`: events that match exactly one job (`claude.yml:build`) are `issues`, `issue_comment`, `pull_request_review_comment`, and `pull_request_review`. Build `if` contains `["OWNER","MEMBER","COLLABORATOR"]` and `'opened'`, and does not contain `assigned` or `draft`. Keep the sonnet, timeout 30, concurrency, and cancel-in-progress assertions. Review job assertions in that file stay valid.
- `claude_builder_job_test.dart`: assert the allowed-tools string and the disallowed-tools string equal the `claude_args` lines above (one each). Header before `steps:` contains `actions: read` plus the four write/id-token permissions, and does not contain `contents: read`. Still no `github_token:`, no `anthropic_api_key`, no `secrets.VERCEL_`. Contains `track_progress: true`, `gh pr create`, `claude[bot]`, and `--append-system-prompt`. Allowed tools do not contain `Bash(git push:*)` or `flutter build web` or `gh pr merge`.

Do not break `test/repo/merge_gate_test.dart` (job `permissions:` block remains, `--max-turns` >= 100, no admin). Run:

`flutter test test/repo/claude_builder_workflow_test.dart test/repo/claude_builder_job_test.dart test/repo/merge_gate_test.dart`

Commit: `test(KIN-124): match the Claude build workflow to informed-news`

## Task 3: PR title check

Files: `scripts/check-pr-title.mjs` (new), `.github/workflows/pr-title.yml` (new), `test/repo/pr_title_test.dart` (new).

Script: port informed-news `scripts/check-pr-title.mjs`. Replace `NEWS` with `KIN` in `KEY`, `KEYS_ONLY_SCOPE`, and `RULE`. Same types, same keyless set, same header regex, same `isMain` guard. No new npm dependency. Node builtins only.

Workflow:

```yaml
name: PR title

on:
  pull_request:
    branches:
      - main
    types: [opened, edited, synchronize, reopened]

permissions:
  contents: read

jobs:
  pr-title:
    name: PR title
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v7

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: '22'

      # The title is untrusted input: pass it through env, never interpolate it into run.
      - name: Check PR title is a Conventional Commit listing every key
        env:
          PR_TITLE: ${{ github.event.pull_request.title }}
        run: node scripts/check-pr-title.mjs
```

Dart test `test/repo/pr_title_test.dart`:

- Workflow `name: PR title` and job `name: PR title`.
- Types line is exactly `    types: [opened, edited, synchronize, reopened]`.
- `run:` line is exactly `        run: node scripts/check-pr-title.mjs` and that line contains no `${{`.
- Env uses `PR_TITLE: ${{ github.event.pull_request.title }}`.
- `node-version: '22'`, `actions/checkout@v7`, `contents: read`.
- `.github/workflows/claude-review.yml` types line does not contain `edited`.
- Spawn `node scripts/check-pr-title.mjs` with `PR_TITLE` set (parent env included). Exit 0 for:
  - `ci(KIN-124): Claude workflow parity with informed-news and a PR-title check`
  - `feat(KIN-1): add a chapter`
  - `fix(KIN-1, KIN-2): two keys`
  - `docs: notes only`
  - `feat(KIN-1)!: breaking`
- Exit non-zero for:
  - `not a title`
  - `feat: missing key`
  - `feat(KIN-1): mentions KIN-9 in the subject`
  - `feat(KIN-1, extra): mixed scope`
  - `` (empty)

Run `flutter test test/repo/pr_title_test.dart`.

Commit: `test(KIN-124): require a Conventional Commit PR title with KIN keys`

## Task 4: Docs for the new contract

Files: `CLAUDE.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/WHATS_NEW.md`, `CONTRIBUTING.md`, `.cursor/skills/kin-ship-loop/SKILL.md`, `test/repo/kin_ship_loop_skill_test.dart`.

Do not edit `docs/VISION.md`.

`CLAUDE.md` "When reviewing a PR": open with the two-pass order. Pass 1 is acceptance criteria from the PR body and the linked issue; if neither states criteria, say so and invent none. Pass 2 is the existing checklist. Keep the title bullet: a Conventional Commit naming every KIN key, one commit per ticket. Mention that the `PR title` check enforces that shape.

`CLAUDE.md` ship-loop bullet: both builders squash (`gh pr merge <n> --squash --delete-branch`). Phil still says "ship it". Do not drop the never-merge sentence.

`docs/DECISIONS.md`: newest entry `## 2026-11-13 — Opus reviews, Sonnet builds, a PR-title check, squash-only merges`. Status Accepted (Phil, 2026-11-13). Jira KIN-124, epic KIN-75. Record:

1. Automatic review uses `claude-opus-5-5`. Builds stay `claude-sonnet-5-5`.
2. Review is two passes, comments only, bots `cursor[bot],claude[bot],github-actions[bot]`, never `*`. It does not run on `edited`.
3. `PR title` runs on open, edit, synchronize, and reopen. Node script, title via `PR_TITLE` only.
4. `claude.yml` drops `issues: assigned` and draft guards, adds `pull_request_review` submitted and `COLLABORATOR`, and `actions: read`. Follow-up commits push only `git push origin HEAD` or `git push -u origin HEAD`.
5. Squash-only. Every pull request merges with `gh pr merge <n> --squash --delete-branch`. This supersedes the 2026-11-03 split (Claude squash, Cursor rebase) and the 2026-10-22 single-squash / multi-rebase rule. The squash title is what semantic-release reads, so it carries the bump and every KIN key. Leave the old sentences in place and add "Superseded 2026-11-13: every pull request squashes." beside them.
6. No ruleset in this change. Phil may add one later by hand (0 approvals, last-push approval off, squash-only, `PR title` required). KIN-73 stays deferred.
7. VISION.md is unchanged.

`docs/ROADMAP.md`: KIN-119 stays **Done**. Add KIN-124 to the KIN-75 table after KIN-119 as **In Progress**, Approach SDD, summary the parity work. Mention it in Current next. Do not mark it Done.

`docs/WHATS_NEW.md`: `## 2026-11-14` then `**No user-visible change.**` Newest first.

`CONTRIBUTING.md` and `kin-ship-loop` SKILL.md: live merge instructions say every pull request squashes. Multi-ticket PRs still use one commit per ticket on the branch; the squash title names every key. Replace the Cursor rebase commands with the squash command. Keep "Builders never merge" and "ship it".

`test/repo/kin_ship_loop_skill_test.dart`: the multi-ticket test expects `gh pr merge <n> --squash --delete-branch` and does not require the rebase command.

Run:

`flutter test test/repo/claude_review_workflow_test.dart test/repo/claude_builder_workflow_test.dart test/repo/claude_builder_job_test.dart test/repo/claude_builder_rules_test.dart test/repo/merge_gate_test.dart test/repo/pr_title_test.dart test/repo/kin_ship_loop_skill_test.dart`

Commit: `docs(KIN-124): record Opus reviews, the PR-title check, and squash-only merges`

## Done when

Focused tests above pass. Controller then runs `flutter analyze --fatal-infos` and `flutter test` once, squashes to the single `ci(KIN-124)` commit, pushes, and opens the PR. Do not merge.
