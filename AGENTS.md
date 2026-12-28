# AI Agent Guidelines for Kaiomen

## Project overview

Kaiomen is a Flutter (Dart) gamified Bible reading app for unchurched Gen Z. **Web-first** on Flutter web (responsive mobile browser); native store builds may come later — see [docs/VISION.md](docs/VISION.md) and [docs/DECISIONS.md](docs/DECISIONS.md). Two tracks:

1. **The Big Story** — 50 curated story units (`assets/content/big_story/story_NNN_*.json`)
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
- `flutter build web --release` — release web compile (CI runs it)
- `tool/smoke_web.sh [base-url]` — Playwright smoke of that web build (local `build/web` when the URL is omitted)
- `flutter run` — app (device / simulator / Chrome for web)

Preview deploys are documented in [docs/DEPLOY.md](docs/DEPLOY.md).

CI runs `flutter analyze --fatal-infos`, `flutter test`, and `flutter build web --release` on every PR; commit conventions and releases are in [CONTRIBUTING.md](CONTRIBUTING.md). Non-draft PRs also get an automatic Claude Code review against [CLAUDE.md](CLAUDE.md) (comments only; see [DECISIONS.md](docs/DECISIONS.md)).

## Work hours

- No agent activity on this project Monday to Friday, 9:00am to 6:00pm America/New_York. The zone handles daylight saving; do not use a fixed UTC offset.
- Activity means commits, pushes, branches, opening or editing PRs and issues, PR or issue comments, reviews, merges, Jira writes, and starting scheduled or cloud agent runs.
- If a run starts inside the window, check the time first and stop without acting: no comment, no commit, no Jira write. Do not queue the work yourself; Phil restarts it after hours.
- Exception: the automatic Claude Code PR review (`claude-review`) runs at any hour, because it only posts review comments (KIN-160). Building, commits, pushes, merges and Jira writes stay on the clock.
- Merges happen only after 6:00pm ET on weekdays, or at weekends, because a merge to `main` starts semantic-release and the preview deploy.
- Phil can override for a specific action by saying so explicitly.
- No workflow enforces this yet. Enforcement is a separate ticket.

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
- Jev MCP key lives in `~/.config/jev-mcp/env`, outside the repo.

### Product don’ts (v1)

- No leaderboards, hearts/lives, or social features
- Do not send notifications on the user’s Sabbath day (`settings.sabbath_day`)

## Jira

Kaiomen work uses the **KIN** project on Atlassian (`informedcrew.atlassian.net`). Prefer JQL `project = KIN`. Confluence space: **KIN**. Connection defaults: `.cursor/rules/jira-kin.mdc`. Skills that need an issue tracker (e.g. `/code-review` fetching the spec) read [docs/agents/issue-tracker.md](docs/agents/issue-tracker.md).

**Item ordering:** [docs/ROADMAP.md](docs/ROADMAP.md) — prefer the **web-first** batch under epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75) (docs, Firebase web, CI web build, web shell) alongside Phase 1 foundation (**KIN-13/14**, KIN-56/57). Store/polish epics are **native-later**. Full path plan: [docs/plans/kin_post-ui_path.plan.md](docs/plans/kin_post-ui_path.plan.md).

## Agent skill loop

Repo-local skills live under `.cursor/skills/` (see [docs/AGENT_SKILLS.md](docs/AGENT_SKILLS.md)). Skills are the up-to-date source of truth; where a skill and a rule conflict, the skill wins. Mid-epic: do not re-grill finished work; new discoveries become additional KIN items.

1. **Shape first:** `/find-skills` → `/grill-me` → `/frontend-design` and/or `/prototype` / `/image-to-code` until scope is sharp. Do not start product implementation from a vague idea.
2. **Gate:** create or update a **KIN** issue only when scope, UX direction, and open questions are resolved.
3. **Build:** `/tdd` or `/subagent-driven-development` per `/kin-ship-loop` Approach → `/agent-browser` / `/diagnosing-bugs` → `/skill-creator` / `/mcp-builder` as needed.
4. **Ship:** `/kin-ship-loop` — In Progress → (chosen approach) → `docs/WHATS_NEW.md` (or **No user-visible change.**) → PR/merge when asked → Done → delete SDD plan.
5. **Product invariants still win** (Hive-first, services for Firebase, no v1 social/leaderboards). Keep throwaway prototypes off the default product entry routes.

**Cursor (now Grok Build) is paused** (Phil, 2026-12-27). Claude builds most things for now, whichever builder a ticket names. Cursor comes back once a Grok upgrade can develop at Claude's level, and Phil says when. The skill keeps the steps that apply again then.

Claude TDD pull requests update `docs/WHATS_NEW.md` themselves. When one is behind `origin/main` and needs it, or conflicts with it, a Claude session merges `origin/main` into the branch, keeps every What's New entry from both sides, changes no behavior beyond the conflict, runs the tests, and pushes normally. No rebase and no force-push. The `@claude` issue builder cannot fetch or merge, so do not mention @claude for this. `docs/ROADMAP.md`, `docs/DECISIONS.md`, `docs/VISION.md`, and repo skills are updated in a separate docs catch-up pull request, which a Claude session writes when Phil asks. Repo skills win over `.cursor/rules/`.

### Skill cheat sheet

| Invoke | Does | When |
|--------|------|------|
| `/find-skills` | Searches/installs skills from the open ecosystem | “Is there a skill for X?” / missing capability |
| `/grill-me` | Relentless interview to sharpen a plan (uses companion `grilling`) | Idea or design is fuzzy; before tickets |
| `/frontend-design` | Pushes distinctive UI direction; avoids generic AI look | New or reshaped UI |
| `/prototype` | Throwaway code to answer one design/logic question | Sanity-check state model or UI variants |
| `/image-to-code` | Generate/analyze design images, then match in code | Vision-led UI from mocks/refs |
| `/subagent-driven-development` | Fresh implementer subagent per task + review loop | Executing a **grilled** multi-step plan |
| `/tdd` | Red → green loop; tests at agreed seams through public interfaces | Building a feature or fixing a bug test-first |
| `/codebase-design` | Deep-module vocabulary (module, interface, seam, adapter) + design-it-twice | Shaping a module interface or deciding where a seam goes |
| `/flutter-apply-architecture-best-practices` | Layering (views, services, repositories) mapped onto Riverpod + feature-first | Structuring a new feature or refactoring one |
| `/flutter-add-widget-test` | Widget tests with `WidgetTester` / finders | Covering a screen or widget |
| `/flutter-build-responsive-layout` | `LayoutBuilder` / `MediaQuery` adaptive layouts | Screens that must work across phone sizes and web |
| `/flutter-fix-layout-issues` | Diagnose overflow, unbounded constraints, `RenderFlex` errors | Layout exceptions or yellow-black overflow stripes |
| `/flutter-setup-declarative-routing` | GoRouter routes, redirects, deep links | Adding or changing routes |
| `/dart-run-static-analysis` | `dart analyze` / `dart fix` loop | Before commit; clearing analyzer warnings |
| `/firebase-auth-basics` | Firebase Auth setup and sign-in flows | Auth work (behind `lib/core/services/`) |
| `/firebase-firestore` | Firestore data model, queries, security rules | Sync and rules work (Hive stays first) |
| `/firebase-remote-config-basics` | Remote Config parameters and fetch/activate | Feature flags / tunables |
| `/code-review` | Two parallel reviews of a diff: repo standards + code smells, and spec (the KIN ticket) | Before opening a PR; "review since `main`" |
| `/kin-ship-loop` | KIN Jira In Progress → `docs/WHATS_NEW.md` (or **No user-visible change.**) → PR/merge → Done + plan cleanup | Starting/finishing a KIN-* item or merging its PR (only ship entry point)|
| `/fix-ci` | Find failing PR checks, inspect logs, apply focused fixes | PR CI red; used from ship-loop CI-green step |
| `/get-pr-comments` | Summarize review comments on the active PR | Addressing PR feedback |
| `/make-pr-easy-to-review` | Clean noisy history / improve PR description without behavior changes | Before asking for review |
| `/deslop` | Remove AI-generated slop from the branch diff | After agent-heavy edits |
| `/verify-this` | Prove a falsifiable claim with baseline vs treatment evidence | “Did this fix it?” / verify before Done |
| `/weekly-review` | Weekly authored-commit synthesis | Status / retro |
| `/what-did-i-get-done` | Authored-commit summary for a time window | Status updates |
| `/agent-browser` | Kaiomen web smoke via `tool/smoke_web.sh` (Playwright). The upstream CLI stub is superseded. | Boot, onboarding, a chapter, or a preview URL |
| `/ios-device-run` | Release build + `devicectl` install/launch on a physical iPhone | Trying the app on a phone; wireless `flutter run` hangs |
| `/diagnosing-bugs` | Gated debug loop: repro → minimize → fix → regression | Hard bugs / “why is this broken/slow?” |
| `/skill-creator` | Author/improve skills and run evals | Packaging a workflow for reuse |
| `/mcp-builder` | Guide to build/test MCP servers | Adding a new MCP integration |
| `/update-skills` | Check copied skills for freshness | Refreshing repo-local skills |
| `/jev` | When to call the `jev` MCP tools (typed judgments) | Verify claims vs evidence, classify/rerank by meaning (dev tooling) |

Full install/copy recipe and licenses: [docs/AGENT_SKILLS.md](docs/AGENT_SKILLS.md).

## Decision order

1. Keep Hive-first UX and offline reading healthy
2. Preserve feature-first + Riverpod / GoRouter patterns
3. Keep Firebase behind services; async sync only
4. Clear, Gen-Z-appropriate copy without churchy jargon overload
5. Avoid v1 scope creep (social, leaderboards, hearts)
