# Agent skills stack (portable recipe)

Repo-local Cursor skills under `.cursor/skills/`. Everything stays in **this** repository — do not install with `-g` / into `~/.cursor/skills/` as part of this recipe.

Copy this file into another project, run the install commands from that project’s root, and paste the gate blurb into that project’s `AGENTS.md` (swap tracker / product invariants).

## Loop

```
find-skills → grill-me → frontend-design / prototype / image-to-code
        → gate (tracker item)
        → tdd | subagent-driven-development
        → kin-ship-loop
        → agent-browser / diagnosing-bugs
        → skill-creator / mcp-builder
```

1. **Shape first** — pressure-test and prototype until scope is sharp. Do not start product implementation from a vague idea.
2. **Gate** — create/update a tracker item only when scope, UX direction, and open questions are resolved. (Kindling: **KIN** on Atlassian.)
3. **Build / ship** — implement via `/tdd` or SDD per `/kin-ship-loop` Approach rule, then ship-loop for Jira status + PR/merge/Done.
4. **Skills win on conflict with rules** — skills under `.cursor/skills/` are the up-to-date source of truth; where a skill and a `.cursor/rules/` entry conflict, the skill wins. Product hard don’ts in `AGENTS.md` / `.cursorrules` still constrain scope.

Mid-epic: do not re-grill finished work. New discoveries → additional tickets (or edits to open ones).

## Repo-local skills

- `kin-ship-loop` — repo-local KIN ship ritual for Jira, git, and PR handoff.
- `update-skills` — repo-local freshness checker for copied skills in this repository.
- `ios-device-run` — repo-local release build + `devicectl` install/launch on a physical iPhone (bypasses slow wireless `flutter run`).

## Inventory

| Skill | Stage | Upstream |
|-------|--------|----------|
| `find-skills` | Shape | [vercel-labs/skills](https://github.com/vercel-labs/skills) |
| `grill-me` + `grilling` | Shape | [mattpocock/skills](https://github.com/mattpocock/skills) |
| `frontend-design` | Shape | [anthropics/skills](https://github.com/anthropics/skills) |
| `prototype` | Shape | mattpocock/skills |
| `image-to-code` | Shape | [leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) |
| `subagent-driven-development` | Build | [obra/superpowers](https://github.com/obra/superpowers) |
| `tdd` + `codebase-design` | Build | mattpocock/skills |
| `flutter-apply-architecture-best-practices`, `flutter-add-widget-test`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues`, `flutter-setup-declarative-routing`, `dart-run-static-analysis` | Build | [flutter/agent-plugins](https://github.com/flutter/agent-plugins) |
| `firebase-auth-basics`, `firebase-firestore`, `firebase-remote-config-basics` | Build | [firebase/agent-skills](https://github.com/firebase/agent-skills) |
| `code-review` | Verify | mattpocock/skills (reads [docs/agents/issue-tracker.md](agents/issue-tracker.md)) |
| `kin-ship-loop` | Ship | Kindling (repo-local) |
| `fix-ci` | Ship / Verify | [cursor-team-kit](https://github.com/cursor/plugins/tree/main/cursor-team-kit) (copied; not plugin-installed) |
| `get-pr-comments` | Verify | cursor-team-kit |
| `make-pr-easy-to-review` | Verify | cursor-team-kit |
| `deslop` | Verify | cursor-team-kit |
| `verify-this` | Verify | cursor-team-kit |
| `weekly-review` | Verify | cursor-team-kit |
| `what-did-i-get-done` | Verify | cursor-team-kit |
| `update-skills` | Package / Maintain | Informed News portable recipe (repo-local) |
| `agent-browser` | Verify | [vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser) |
| `ios-device-run` | Verify | Kindling (repo-local) |
| `diagnosing-bugs` | Verify | mattpocock/skills |
| `skill-creator` | Package | anthropics/skills |
| `mcp-builder` | Package | anthropics/skills |
| `jev` | Verify / Judge | [jkudish/jev-mcp](https://github.com/jkudish/jev-mcp) (pairs with the `jev` MCP server) |

Also copied: `.cursor/agents/ci-watcher.md` from cursor-team-kit. Team Kit copies note MIT + provenance in each `SKILL.md`.

Licenses: keep each skill’s `LICENSE` / `LICENSE.txt` (MIT / Apache-2.0 mix). Flutter (BSD-3-Clause), Firebase (Apache-2.0) and `jev` (MIT) ship no in-folder license; their notices live in [THIRD_PARTY.md](../THIRD_PARTY.md) so the folders stay identical to upstream for `/update-skills`.

## Install (target repo root, no `-g`)

```bash
npx skills add vercel-labs/skills --skill find-skills -a cursor --copy -y
npx skills add mattpocock/skills --skill grill-me --skill grilling --skill prototype --skill diagnosing-bugs --skill tdd --skill codebase-design --skill code-review -a cursor --copy -y
npx skills add anthropics/skills --skill frontend-design --skill skill-creator --skill mcp-builder -a cursor --copy -y
npx skills add vercel-labs/agent-browser -a cursor --copy -y
npx skills add https://github.com/Leonxlnx/taste-skill --skill image-to-code -a cursor --copy -y
npx skills add obra/superpowers --skill subagent-driven-development -a cursor --copy -y
npx skills add jkudish/jev-mcp --skill jev -a cursor --copy -y
npx skills add flutter/agent-plugins --skill flutter-apply-architecture-best-practices --skill flutter-add-widget-test --skill flutter-build-responsive-layout --skill flutter-fix-layout-issues --skill flutter-setup-declarative-routing --skill dart-run-static-analysis -a cursor --copy -y
npx skills add firebase/agent-skills --skill firebase-auth-basics --skill firebase-firestore --skill firebase-remote-config-basics -a cursor --copy -y
```

If the CLI writes to `.agents/skills/`, move that tree to `.cursor/skills/` and remove `.agents/skills` so only one discovery path is committed:

```bash
mkdir -p .cursor/skills
mv .agents/skills/* .cursor/skills/
rmdir .agents/skills
rmdir .agents 2>/dev/null || true
```

Normalize the `image-to-code` directory name to match frontmatter `name: image-to-code` if the install uses a different folder name.

Keep the repo-local `kin-ship-loop`, `update-skills`, and `ios-device-run` skills (not from upstream). After a refresh, verify they were not overwritten.

### Refresh / update

Prefer `/update-skills` as the check-then-ask path; it refreshes outdated skills and re-applies local overrides. Re-running the `npx skills add …` commands by hand overwrites overridden skills, so re-apply their patches afterwards. Commit the updated `skills-lock.json` (written by the CLI) alongside skill trees so the lockfile matches what’s installed.

The `update-skills` skill itself is copied from the Informed News recipe, not installed with `npx skills add`. Its checker calls the GitHub API and reads `GITHUB_TOKEN` / `GH_TOKEN` when set; without one, a few runs in an hour hit GitHub's unauthenticated rate limit (`GH_TOKEN="$(gh auth token)"` reuses your `gh` login).

Deliberate Kindling edits to copied skills live as patches in `skills-overrides/<skill>.patch` (record them with `update-skills/scripts/record-override.mjs`). The checker and apply script keep those edits instead of flagging or overwriting them. Current overrides:

- `find-skills` — install wording for repo-local skills.
- `frontend-design` — Kindling context (Flutter, `AppColors`, phone viewports).
- `prototype` — Flutter / GoRouter prototype guidance.
- `flutter-apply-architecture-best-practices` — layering mapped onto Riverpod providers and the feature-first layout instead of `ChangeNotifier` MVVM and `lib/data|domain|ui`.
- `subagent-driven-development` — end the turn on background subagents (mirrors `.cursor/rules/no-subagent-timers.mdc`).

## Optional: `agent-browser` CLI

The skill under `.cursor/skills/agent-browser/` is a stub. For scripted browser verification (including Flutter web), install the CLI in the target environment (do **not** vendor the binary into git):

```bash
# Example: project-local
npm i -D agent-browser
npx agent-browser install   # Chrome for Testing
```

Or install globally / use `npx agent-browser` per the upstream README. Coexists with Cursor’s `cursor-ide-browser` MCP (IDE tabs vs scripted CLI). For native iOS/Android UI, prefer Flutter integration tests / device tooling over agent-browser.

## Optional: Jev MCP (TypeSafe System One)

`.cursor/mcp.json` registers `jev` → `npx -y @jkudish/jev-mcp@<pinned>` (community MIT package, Node 22+). It gives the agent typed judgment tools (`jev_verify`, `jev_screen`, `jev_classify`, `jev_rerank`, `jev_decide`, `jev_extract`, `jev_noul`, …) backed by TypeSafe's Jev; the `jev` skill tells the agent when to call them.

The key is read from a per-user file outside the repo (shared with other projects on this machine), so the server never sees this repo's secrets:

```bash
mkdir -p ~/.config/jev-mcp && chmod 700 ~/.config/jev-mcp
(umask 177 && echo 'TYPESAFE_API_KEY=…' > ~/.config/jev-mcp/env)
```

`JEV_PROVIDER=typesafe` blocks provider auto-detection; `JEV_MCP_MODEL` is pinned. Verify in Cursor Settings → MCP (`jev` connected); logs under Output → MCP Logs.

Dev tooling only: Jev is not part of the app.

## Invoke

In Cursor Agent chat: `/skill-name` (e.g. `/grill-me`) or `@` attach. Model-invoked skills may auto-apply when relevant; `grill-me` is user-invoked (`disable-model-invocation: true`).

## Copy into another repo

1. Copy this file to the other repo as `docs/AGENT_SKILLS.md`.
2. From **that** repo’s root, run the install block above.
3. Paste the gate section from `AGENTS.md` (Agent skill loop), swapping tracker name and product invariants.
4. Commit `.cursor/skills/**`, this doc, and the AGENTS update in **that** repo only.

## Adopting mid-epic

| Situation | Action |
|-----------|--------|
| Completed / accepted items | Leave them |
| Vague / unstarted ideas | Shape loop before implementation |
| New need from grilling | Additional tracker item |
| Change to an open item | Edit that issue |
| Rework of shipped work | Explicit follow-up ticket for the delta |

## Kindling notes

- Tracker: **KIN** (`informedcrew.atlassian.net`). Prefer JQL `project = KIN`. See `.cursor/rules/jira-kin.mdc`.
- What’s next: [docs/ROADMAP.md](ROADMAP.md) (not open To Do alone).
- Stack: Flutter (Dart), Riverpod, GoRouter, Hive offline-first + async Firestore sync. Feature-first under `lib/features/`.
- Ship ritual: `/kin-ship-loop`. Always-on guardrails: `.cursor/rules/jira-kin.mdc`, `kin-roadmap.mdc`, `no-subagent-timers.mdc`.
- Skills win where they conflict with rules; product hard don’ts in [AGENTS.md](../AGENTS.md) / `.cursorrules` still constrain scope: no leaderboards/hearts/social in v1; Hive-first UI (never block on Firestore); no Sabbath-day notifications.
- Local-only skills (not in `skills-lock.json`): `kin-ship-loop`, `update-skills`, `ios-device-run`.
