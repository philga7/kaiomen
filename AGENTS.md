# AI Agent Guidelines for Kindling

## Project overview

Kindling is a Flutter (Dart) gamified Bible reading app for unchurched Gen Z. Two tracks:

1. **The Big Story** — 50 curated story units (`assets/content/big_story/`)
2. **The Discipline** — daily chapter reading

WEB Bible text is bundled as local JSON assets — never fetch from the network in MVP.

## Architecture

- Feature-first: `lib/features/{feature}/screens|providers|models`
- State: Riverpod (`flutter_riverpod` + `riverpod_annotation`)
- Navigation: GoRouter
- Local storage: Hive (offline-first); Firestore sync is async and must not block UI
- Firebase only via service classes in `lib/core/services/` — never from widgets
- Use `AsyncNotifierProvider` for Firebase operations
- `setState` only for ephemeral UI animation state

## Default commands

- `flutter pub get` — dependencies
- `flutter analyze` — static analysis
- `flutter test` — unit / widget tests
- `flutter run` — app (device / simulator / Chrome for web)

## Running in a Cloud Agent

Cursor Cloud Agents (and bots that start them) run on a fresh Ubuntu VM with only what this repo commits. Every skill, rule, and script the SDD + ship flow uses lives under `.cursor/` — nothing comes from a local machine. Shared vs repo-specific files: [docs/PROPAGATING-SKILLS.md](docs/PROPAGATING-SKILLS.md).

- **Runtime:** Flutter 3.44.5 stable (Dart 3.12), pinned in `.cursor/cloud-agent-install.sh`. No Node needed.
- **Install:** `.cursor/environment.json` runs `bash .cursor/cloud-agent-install.sh` at Build time: clones Flutter `3.44.5` into `~/flutter` if it isn't there already, then `flutter pub get`. Builds don't keep exported variables, so start each shell with `export PATH="$HOME/flutter/bin:$PATH"`. Re-run the script after switching to a branch that changes `pubspec.yaml`.
- **Test suites:**

| Command | Needs | In PR CI |
|---------|-------|----------|
| `flutter analyze` | Flutter SDK | No |
| `flutter test` | Flutter SDK (unit + widget tests run headless; no Firebase, no network) | No |
| `bash .cursor/skills/subagent-driven-development/tests/scripts.test.sh` | bash, git, awk | Yes (`.github/workflows/agent-skills.yml`) |

  No suite needs Docker. Device / simulator runs (`flutter run`, iOS and Android builds, Firebase-backed flows) can't run on the VM. List anything you couldn't verify under "Not verified in the cloud VM" in the PR body. There is no product CI yet, so paste `flutter analyze` / `flutter test` results into the PR's Test plan.
- **No secrets:** no Firebase service accounts or `.env`; nothing in the suites above needs them.
- **`gh` may be missing:** check `command -v gh`. Without it, push the branch and use the harness's PR creation or `https://github.com/philga7/kindling/compare/main...<branch>?expand=1`.
- **MCP:** the only server in `.cursor/mcp.json` is Atlassian (OAuth, local only). Jira steps go in the PR body per `/kin-ship-loop` § Cloud agent notes.
- **Build path:** use `/subagent-driven-development` with subagents when the harness has a subagent / Task tool. Without one, use the ship loop's **focused build** (inline execution, same ledger, self-review with `.cursor/skills/requesting-code-review/code-reviewer.md`) and note that in the PR body's "Build path" section.
- **Finish:** push the feat branch and open a PR; never merge or push to `main` from a cloud run.

## Agent responsibilities

### Code generation

- Follow Flutter/Dart style; files `snake_case`, classes `PascalCase`
- Prefer `const` constructors
- Colors only from `AppColors` — never hardcode hex in widgets
- User-facing strings in a constants file (l10n-ready)
- Prefer changes under the feature that owns the surface; keep Firebase behind services

### Data & sync

- Show Hive data first; Firestore reads must not block the UI
- Firestore paths: `users/{uid}/stats`, `users/{uid}/settings`, etc.
- Never commit secrets (Firebase private keys, `.env`, service-account JSON)

### Product don’ts (v1)

- No leaderboards, hearts/lives, or social features
- Do not send notifications on the user’s Sabbath day (`settings.sabbath_day`)

## Jira

Kindling work uses the **KIN** project on Atlassian (`informedcrew.atlassian.net`). Prefer JQL `project = KIN`. Connection defaults: `.cursor/rules/jira-kin.mdc`.

**Item ordering:** [docs/ROADMAP.md](docs/ROADMAP.md) — current next is Phase 1 foundation (start **KIN-23**). Do not pick polish/ship epics unless the user reorders. Full path plan: [docs/plans/kin_post-ui_path.plan.md](docs/plans/kin_post-ui_path.plan.md).

## Agent skill loop

Repo-local skills live under `.cursor/skills/` (see [docs/AGENT_SKILLS.md](docs/AGENT_SKILLS.md)). They do not override this file, `.cursorrules`, or `.cursor/rules/`. Mid-epic: do not re-grill finished work; new discoveries become additional KIN items.

1. **Shape first:** `/find-skills` → `/grill-me` → `/frontend-design` and/or `/prototype` / `/image-to-code` until scope is sharp. Do not start product implementation from a vague idea.
2. **Gate:** create or update a **KIN** issue only when scope, UX direction, and open questions are resolved.
3. **Build:** `/subagent-driven-development` → `/agent-browser` / `/diagnosing-bugs` → `/skill-creator` / `/mcp-builder` as needed.
4. **Ship:** `/kin-ship-loop` — In Progress → (SDD) → PR/merge when asked → Done → delete SDD plan.
5. **Product invariants still win** (Hive-first, services for Firebase, no v1 social/leaderboards). Keep throwaway prototypes off the default product entry routes.

### Skill cheat sheet

| Invoke | Does | When |
|--------|------|------|
| `/find-skills` | Searches/installs skills from the open ecosystem | “Is there a skill for X?” / missing capability |
| `/grill-me` | Relentless interview to sharpen a plan (uses companion `grilling`) | Idea or design is fuzzy; before tickets |
| `/frontend-design` | Pushes distinctive UI direction; avoids generic AI look | New or reshaped UI |
| `/prototype` | Throwaway code to answer one design/logic question | Sanity-check state model or UI variants |
| `/image-to-code` | Generate/analyze design images, then match in code | Vision-led UI from mocks/refs |
| `/subagent-driven-development` | Fresh implementer subagent per task + review loop | Executing a **grilled** multi-step plan |
| `/using-git-worktrees` · `/requesting-code-review` · `/finishing-a-development-branch` | SDD companions: isolation, final reviewer template, finish menu | Pulled in by SDD; `/kin-ship-loop` decides how a branch ends here |
| `/verification-before-completion` | Evidence before any "done / passing / fixed" claim | Before marking a task complete, committing, or opening a PR |
| `/kin-ship-loop` | KIN Jira In Progress → PR/merge → Done + plan cleanup | Starting/finishing a KIN-* item or merging its PR |
| `/agent-browser` | Scripted browser CLI (stub skill; install CLI separately) | Flutter web / web surfaces; not primary for native |
| `/diagnosing-bugs` | Gated debug loop: repro → minimize → fix → regression | Hard bugs / “why is this broken/slow?” |
| `/skill-creator` | Author/improve skills and run evals | Packaging a workflow for reuse |
| `/mcp-builder` | Guide to build/test MCP servers | Adding a new MCP integration |

Full install/copy recipe and licenses: [docs/AGENT_SKILLS.md](docs/AGENT_SKILLS.md).

## Decision order

1. Keep Hive-first UX and offline reading healthy
2. Preserve feature-first + Riverpod / GoRouter patterns
3. Keep Firebase behind services; async sync only
4. Clear, Gen-Z-appropriate copy without churchy jargon overload
5. Avoid v1 scope creep (social, leaderboards, hearts)
