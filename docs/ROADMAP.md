# KIN roadmap (agent pointer)

Single place for **item ordering**. Jira remains the status source of truth; this file is the preferred sequence when a new thread asks “what’s next?”

Tracker: **KIN** on [informedcrew.atlassian.net](https://informedcrew.atlassian.net). Prefer JQL `project = KIN`.

Product direction: [VISION.md](VISION.md) · decisions: [DECISIONS.md](DECISIONS.md).  
Full path-forward plan (pre–web-first detail): [docs/plans/kin_post-ui_path.plan.md](plans/kin_post-ui_path.plan.md).

## Current next

UI epic is Done. Vertical-slice foundation (KIN-19/17/23/16) is Done. Streak/XP providers (KIN-13/14), brand-icon CI/test follow-ups (KIN-96/97), and the responsive shell + router gate (KIN-79/80) are Done. **Platform decision:** web-first on Flutter web ([KIN-75](https://informedcrew.atlassian.net/browse/KIN-75); [DECISIONS.md](DECISIONS.md)). Web enablement through KIN-78/81 is Done.

| Order | Key | Summary |
|-------|-----|---------|
| — | [KIN-72](https://informedcrew.atlassian.net/browse/KIN-72) | Chore: pin `conventional-changelog-conventionalcommits` to ^9.3.1 (release notes) — **Backlog** |
| — | [KIN-73](https://informedcrew.atlassian.net/browse/KIN-73) | Enforce CI on `main` — **Backlog**. The ruleset exists but is off: it needs the release deploy key first, or releases stop (DECISIONS 2026-12-27). Until then the merge gate is process ([KIN-119](https://informedcrew.atlassian.net/browse/KIN-119)). Still before the first **public web deploy** |
| — | [KIN-105](https://informedcrew.atlassian.net/browse/KIN-105) | Repo test that a called workflow stays inside the caller's permissions — **To Do** (no epic) |

**Next:** none in KIN-75 comes first. Build from the launch list below, in its order. [KIN-95](https://informedcrew.atlassian.net/browse/KIN-95) is **Done**, and so is the production cut: Kaiomen is live at `kaiomen.informedcrew.com`, behind Cloudflare Access, and each release deploys there. The latest release is v0.31.0 (2026-12-27).

Waiting on a person: [KIN-92](https://informedcrew.atlassian.net/browse/KIN-92) stays **In Review** until a VoiceOver or ChromeVox pass. [KIN-89](https://informedcrew.atlassian.net/browse/KIN-89) waits on Phil. [KIN-184](https://informedcrew.atlassian.net/browse/KIN-184) and [KIN-186](https://informedcrew.atlassian.net/browse/KIN-186) need a plan. [KIN-86](https://informedcrew.atlassian.net/browse/KIN-86) is **Backlog**.

### Launch list — build order

Launch scope is Phil's, 2026-12-18: accounts and sync, Big Story content and progress, and reliability first; then rest day, Grace Reset, milestones, web polish and analytics. The order below is the one he approved on 2026-12-26, plus [KIN-202](https://informedcrew.atlassian.net/browse/KIN-202) and [KIN-208](https://informedcrew.atlassian.net/browse/KIN-208). A row can start when everything it waits for is **Done**.

| Order | Key | Summary | Waits for |
|-------|-----|---------|-----------|
| 1 | [KIN-190](https://informedcrew.atlassian.net/browse/KIN-190) | Sync 3: load and save an account's progress — **To Do** | ready |
| 2 | [KIN-191](https://informedcrew.atlassian.net/browse/KIN-191) | Sync 4: sync while the app is used — **To Do** | KIN-190 |
| 3 | [KIN-192](https://informedcrew.atlassian.net/browse/KIN-192) | Sync 5: reading history — **To Do** | KIN-191 |
| 4 | [KIN-194](https://informedcrew.atlassian.net/browse/KIN-194) | Linking 2: account section and sign out — **To Do** | KIN-191 |
| 5 | [KIN-195](https://informedcrew.atlassian.net/browse/KIN-195) | Linking 3: delete my account — **To Do** | KIN-192, KIN-194 |
| 6 | [KIN-198](https://informedcrew.atlassian.net/browse/KIN-198) | Stories 2: reader, quiz and completion read story files — **To Do** | ready |
| 7 | [KIN-204](https://informedcrew.atlassian.net/browse/KIN-204) | Count The Arrival as finished for readers from before story progress was saved — **To Do** | ready |
| 8 | [KIN-199](https://informedcrew.atlassian.net/browse/KIN-199) | Stories 3: next story, locked stories, Home — **To Do** | KIN-198, KIN-204 |
| 9 | [KIN-200](https://informedcrew.atlassian.net/browse/KIN-200) | Stories 4: list of stories — **To Do** | KIN-199 |
| 10 | [KIN-201](https://informedcrew.atlassian.net/browse/KIN-201) | Story words, batch 1: add story 2, draft 3 to 5 — **To Do** | ready; Phil reviews 3 to 5 |
| 11 | [KIN-202](https://informedcrew.atlassian.net/browse/KIN-202) | Browser address stays on `/privacy` after going back to Settings — **To Do** | ready, after the ready rows above |
| 12 | [KIN-196](https://informedcrew.atlassian.net/browse/KIN-196) | Linking 4: turn on the Google button — **To Do** | rows 1 to 5, and Phil's console steps |
| 13 | [KIN-208](https://informedcrew.atlassian.net/browse/KIN-208) | Keep Home's XP line and ledger rows whole at 320px — **In Progress** | nothing |

Also in launch scope, and needing a person: [KIN-22](https://informedcrew.atlassian.net/browse/KIN-22) and [KIN-63](https://informedcrew.atlassian.net/browse/KIN-63) (story review), [KIN-40](https://informedcrew.atlassian.net/browse/KIN-40) (check the `sign_in` event after KIN-196), [KIN-46](https://informedcrew.atlassian.net/browse/KIN-46) then [KIN-47](https://informedcrew.atlassian.net/browse/KIN-47) (dark mode), [KIN-60](https://informedcrew.atlassian.net/browse/KIN-60) and [KIN-61](https://informedcrew.atlassian.net/browse/KIN-61) (QA passes). [KIN-18](https://informedcrew.atlassian.net/browse/KIN-18), [KIN-20](https://informedcrew.atlassian.net/browse/KIN-20) and [KIN-27](https://informedcrew.atlassian.net/browse/KIN-27) are umbrellas: close each when its parts are Done. [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24) (Apple sign-in) moved to native-later on 2026-12-22.

**Done from the launch list:** [KIN-15](https://informedcrew.atlassian.net/browse/KIN-15), [KIN-127](https://informedcrew.atlassian.net/browse/KIN-127), [KIN-148](https://informedcrew.atlassian.net/browse/KIN-148), [KIN-158](https://informedcrew.atlassian.net/browse/KIN-158), [KIN-67](https://informedcrew.atlassian.net/browse/KIN-67), [KIN-181](https://informedcrew.atlassian.net/browse/KIN-181), [KIN-26](https://informedcrew.atlassian.net/browse/KIN-26), [KIN-25](https://informedcrew.atlassian.net/browse/KIN-25) (hidden), [KIN-98](https://informedcrew.atlassian.net/browse/KIN-98), [KIN-28](https://informedcrew.atlassian.net/browse/KIN-28), [KIN-29](https://informedcrew.atlassian.net/browse/KIN-29) (covered by KIN-98), [KIN-159](https://informedcrew.atlassian.net/browse/KIN-159), [KIN-30](https://informedcrew.atlassian.net/browse/KIN-30) (folded into KIN-159), [KIN-91](https://informedcrew.atlassian.net/browse/KIN-91), [KIN-182](https://informedcrew.atlassian.net/browse/KIN-182), [KIN-183](https://informedcrew.atlassian.net/browse/KIN-183), [KIN-93](https://informedcrew.atlassian.net/browse/KIN-93), [KIN-36](https://informedcrew.atlassian.net/browse/KIN-36), [KIN-37](https://informedcrew.atlassian.net/browse/KIN-37), [KIN-38](https://informedcrew.atlassian.net/browse/KIN-38), [KIN-39](https://informedcrew.atlassian.net/browse/KIN-39), [KIN-187](https://informedcrew.atlassian.net/browse/KIN-187), [KIN-188](https://informedcrew.atlassian.net/browse/KIN-188), [KIN-189](https://informedcrew.atlassian.net/browse/KIN-189), [KIN-193](https://informedcrew.atlassian.net/browse/KIN-193), [KIN-197](https://informedcrew.atlassian.net/browse/KIN-197).

### Ledger look ([KIN-167](https://informedcrew.atlassian.net/browse/KIN-167))

| Order | Key | Summary |
|-------|-----|---------|
| 1–6 | [KIN-168](https://informedcrew.atlassian.net/browse/KIN-168)–[KIN-173](https://informedcrew.atlassian.net/browse/KIN-173) | Tokens, widgets, reading history, readers, quiz, Home — **Done** |
| 7 | [KIN-174](https://informedcrew.atlassian.net/browse/KIN-174) | Profile becomes "Your ledger" — **To Do** |
| 8 | [KIN-175](https://informedcrew.atlassian.net/browse/KIN-175) | Onboarding, Settings, Sign-in and Completion — **To Do** |

[KIN-180](https://informedcrew.atlassian.net/browse/KIN-180) (repeated story rows on Home) is **Done**. KIN-174 and KIN-175 are not in the overnight build's scope.

Do not open polish/store epics ([KIN-7](https://informedcrew.atlassian.net/browse/KIN-7)–[KIN-9](https://informedcrew.atlassian.net/browse/KIN-9), [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12)) as current work — they are **native-later** ([KIN-89](https://informedcrew.atlassian.net/browse/KIN-89)).

### Web-first epic ([KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)) — preferred order

| Order | Key | Summary | Approach |
|-------|-----|---------|----------|
| 1 | [KIN-76](https://informedcrew.atlassian.net/browse/KIN-76) | Docs: VISION, DECISIONS, README/AGENTS/spec, remove `.cursorrules` — **Done** | SDD |
| 1b | [KIN-90](https://informedcrew.atlassian.net/browse/KIN-90) | Claude Code PR review (CLAUDE.md + claude-review.yml) — **Done** | SDD |
| 2 | [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77) | Firebase web app + web `firebase_options` — **Done** | SDD |
| 3 | [KIN-82](https://informedcrew.atlassian.net/browse/KIN-82) | CI `flutter build web --release` — **Done** | TDD |
| 4 | [KIN-78](https://informedcrew.atlassian.net/browse/KIN-78) | Audit native-only plugins for web — **Done** | SDD |
| 5 | [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) | Brand web shell (index/manifest/icons) — **Done** | SDD |
| 5b | [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48) | Final app icon + web icon set (epic KIN-9; web-only, native → KIN-49) — **Done** | SDD |
| 6 | [KIN-79](https://informedcrew.atlassian.net/browse/KIN-79) | Responsive app shell + breakpoints — **Done** | SDD |
| 7 | [KIN-80](https://informedcrew.atlassian.net/browse/KIN-80) | Router: onboarding gate + browser URL/back — **Done** | SDD |
| 8 | [KIN-88](https://informedcrew.atlassian.net/browse/KIN-88) | Ship-loop skill: multi-ticket PRs, DECISIONS/VISION, Atlassian MCP name — **Done** | TDD |
| 9 | [KIN-89](https://informedcrew.atlassian.net/browse/KIN-89) | Re-baseline store-shaped tickets native-later — **To Do** (waits on Phil) | SDD |
| 10 | [KIN-85](https://informedcrew.atlassian.net/browse/KIN-85) | Browser storage durability (persist + guest nudge) — **Done** | SDD |
| 10b | [KIN-101](https://informedcrew.atlassian.net/browse/KIN-101) | Home Discipline card heading overflow at narrow widths — **Done** | TDD |
| 10c | [KIN-102](https://informedcrew.atlassian.net/browse/KIN-102) | Dark theme consistent across screens (or pin light until ready) — **Done** | SDD |
| 11 | [KIN-84](https://informedcrew.atlassian.net/browse/KIN-84) | Faster Bible loading on web (split/lazy-load + cache) — **Done** | SDD |
| 12 | [KIN-86](https://informedcrew.atlassian.net/browse/KIN-86) | Decision: notifications on web (Web Push vs defer) — **Backlog** | TDD |
| 13 | [KIN-87](https://informedcrew.atlassian.net/browse/KIN-87) | Browser smoke tests (agent-browser or integration) — **Done** | SDD |
| 14 | [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83) | Deploy Flutter web to Vercel + PR previews — **Done** (hosting moves to Cloudflare in [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155)). Production URL stays [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94) | SDD |
| 15 | [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94) | Production host `kindling.informedcrew.com` (decision 2026-11-17). DNS, certificate, and the Firebase authorized domain are done — **Done**. The Apple Services ID belongs to [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24) | TDD |
| 16 | [KIN-91](https://informedcrew.atlassian.net/browse/KIN-91) | Web performance budget: renderer, bundle size, offline app shell — **Done** (#112). Size check in CI: [KIN-182](https://informedcrew.atlassian.net/browse/KIN-182) — **Done** (#117). Offline loading is [KIN-184](https://informedcrew.atlassian.net/browse/KIN-184) — **To Do** (needs a plan) | TDD |
| 17 | [KIN-92](https://informedcrew.atlassian.net/browse/KIN-92) | Web accessibility + semantics/meta tags pass — **In Review** | SDD |
| 17b | [KIN-106](https://informedcrew.atlassian.net/browse/KIN-106) | Onboarding step 3 hides the rest-day picker on a desktop window — **Done** | TDD |
| 17c | [KIN-108](https://informedcrew.atlassian.net/browse/KIN-108) | An unknown story id has no not-found state — **Done** | TDD |
| 17d | [KIN-110](https://informedcrew.atlassian.net/browse/KIN-110) | Discipline card quote is from a different chapter — **Done** | TDD |
| 17e | [KIN-111](https://informedcrew.atlassian.net/browse/KIN-111) | Begin Reading ignores the first click — **Done** | TDD |
| 17f | [KIN-107](https://informedcrew.atlassian.net/browse/KIN-107) | Home and the story reader show different story numbers — **Done** | TDD |
| 17g | [KIN-109](https://informedcrew.atlassian.net/browse/KIN-109) | A fresh guest sees sample profile stats — **Done** | SDD |
| 17h | [KIN-112](https://informedcrew.atlassian.net/browse/KIN-112) | Completion screen still shows a sample streak and opens Story 2 — **Done** | TDD |
| 17i | [KIN-120](https://informedcrew.atlassian.net/browse/KIN-120) | Next Question skips question 2 and awards a perfect score — **Done** | TDD |
| 17j | [KIN-121](https://informedcrew.atlassian.net/browse/KIN-121) | Persist the quiz score and tie completion XP to it — **Done** | SDD |
| 17k | [KIN-122](https://informedcrew.atlassian.net/browse/KIN-122) | Move the perfect-score flag from the URL into the quiz provider — **Done** | SDD |
| 17l | [KIN-126](https://informedcrew.atlassian.net/browse/KIN-126) | Show an "already earned" line when a retake pays nothing — **Done** | TDD |
| 17m | [KIN-129](https://informedcrew.atlassian.net/browse/KIN-129) | Boot overlay follows the system color scheme — **Done** | TDD |
| 17n | [KIN-134](https://informedcrew.atlassian.net/browse/KIN-134) | Pin the light boot-overlay values and add a color-scheme meta tag — **Done** | TDD |
| 17o | [KIN-164](https://informedcrew.atlassian.net/browse/KIN-164) | Desktop shows the rail and a bottom tab bar, and the bar crowds lower content — **Done** (#97). Bar kept for screen readers, now slim and under the content column | TDD |
| 17p | [KIN-165](https://informedcrew.atlassian.net/browse/KIN-165) | Settings back arrow goes to /home instead of /profile — **Done** (#97). Did not reproduce on main; pinned with tests | TDD |
| 17q | [KIN-166](https://informedcrew.atlassian.net/browse/KIN-166) | `/manifest.json` logs CORS errors behind Cloudflare Access — **Done** (#97) | TDD |
| 17r | [KIN-176](https://informedcrew.atlassian.net/browse/KIN-176) | QA recheck of Settings back to Profile on Safari/WebKit (from KIN-165) — **Done** | TDD |
| 17s | [KIN-177](https://informedcrew.atlassian.net/browse/KIN-177) | Wide-window tab bar drifts off centre with a left safe-area inset (from KIN-164) — **Done** (#99) | TDD |
| 17t | [KIN-178](https://informedcrew.atlassian.net/browse/KIN-178) | Floating "Mark as Read" covers scripture — **Done** (#99). The button now sits after the last verse | TDD |
| 17u | [KIN-179](https://informedcrew.atlassian.net/browse/KIN-179) | A story that fits on screen can't be finished — **Done** (#104). No epic | TDD |
| 17v | [KIN-181](https://informedcrew.atlassian.net/browse/KIN-181) | Open the app without waiting for Firebase — **Done** (#111) | TDD |
| 17w | [KIN-186](https://informedcrew.atlassian.net/browse/KIN-186) | Start fresh when a saved-data box won't open — **To Do** (needs a plan) | — |
| 17x | [KIN-202](https://informedcrew.atlassian.net/browse/KIN-202) | Browser address stays on `/privacy` after going back to Settings — **To Do** | TDD |
| 17y | [KIN-203](https://informedcrew.atlassian.net/browse/KIN-203) | Proprietary Sandiebeach LLC license and copyright notices — **Done** (#130) | TDD |
| 18 | [KIN-95](https://informedcrew.atlassian.net/browse/KIN-95) | Repo test: relative Markdown links resolve — **Done** | TDD |
| 19 | [KIN-96](https://informedcrew.atlassian.net/browse/KIN-96) | CI: fail when committed brand icons are stale vs `tool/brand_icons` (from KIN-48) — **Done** | TDD |
| 20 | [KIN-97](https://informedcrew.atlassian.net/browse/KIN-97) | Test: fix stale "newest entry" title in `claude_review_workflow_test` (from KIN-48) — **Done** | TDD |
| 21 | [KIN-113](https://informedcrew.atlassian.net/browse/KIN-113) | claude.yml answers each @claude mention with exactly one run — **Done** | config |
| 22 | [KIN-114](https://informedcrew.atlassian.net/browse/KIN-114) | Flutter ready before Claude builds; pull requests opened as claude[bot] — **Done** | config |
| 23 | [KIN-115](https://informedcrew.atlassian.net/browse/KIN-115) | CLAUDE.md builder rules — **Done** | TDD |
| 24 | [KIN-116](https://informedcrew.atlassian.net/browse/KIN-116) | main requires approval of the last push — **Done** (gate replaced by KIN-119) | config |
| 25 | [KIN-117](https://informedcrew.atlassian.net/browse/KIN-117) | Smoke the Claude builder with a one-line docs issue — **Done** | config |
| 26 | [KIN-118](https://informedcrew.atlassian.net/browse/KIN-118) | let Claude Review run on PRs opened by claude[bot] — **Done** | TDD |
| 27 | [KIN-119](https://informedcrew.atlassian.net/browse/KIN-119) | merge gate is process, not a ruleset — **Done** | TDD |
| 27b | [KIN-124](https://informedcrew.atlassian.net/browse/KIN-124) | Claude workflow parity (Opus review, PR-title check, squash-only merges) — **Done** | SDD |
| 27c | [KIN-135](https://informedcrew.atlassian.net/browse/KIN-135) | A Cursor agent rebases a stale Claude branch onto main and pushes with `--force-with-lease` — **Done** (no workflow change) | docs |
| 28 | [KIN-104](https://informedcrew.atlassian.net/browse/KIN-104) | Production deploy from the tagged release — see the [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140) cut below — **Done** (on since 2026-12-18) | SDD |
| — | [KIN-93](https://informedcrew.atlassian.net/browse/KIN-93) | Analytics service (GA4), under KIN-6 — **Done** (#119), with the privacy page [KIN-183](https://informedcrew.atlassian.net/browse/KIN-183) and the events [KIN-36](https://informedcrew.atlassian.net/browse/KIN-36)–[KIN-39](https://informedcrew.atlassian.net/browse/KIN-39) | TDD |

Also under KIN-75, **To Do** and not picked: [KIN-128](https://informedcrew.atlassian.net/browse/KIN-128), [KIN-130](https://informedcrew.atlassian.net/browse/KIN-130), [KIN-131](https://informedcrew.atlassian.net/browse/KIN-131).

[KIN-123](https://informedcrew.atlassian.net/browse/KIN-123) (word-study spike) is **To Do** and deferred until after launch. It is not part of this table.

### Production (web) ([KIN-140](https://informedcrew.atlassian.net/browse/KIN-140)) — cut order

Guest-only and Hive-local. The sample Big Story ships. Firestore sync does not. Every numbered row is **Done**. Jira's order:

| Order | Key | Summary | Approach |
|-------|-----|---------|----------|
| 1 | [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94) | Host `kindling.informedcrew.com` — decision recorded — **Done** (Apple Services ID stays with [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)). DNS, certificate, authorized domain, and the API-key referrer restriction are done | TDD |
| 2 | [KIN-58](https://informedcrew.atlassian.net/browse/KIN-58) | Deny-all rules deployed to `kindling-prod-7eded` on 2026-11-19 — **Done**. Replaced by per-user rules ([KIN-189](https://informedcrew.atlassian.net/browse/KIN-189)), which Phil published 2026-12-27 | SDD |
| 3 | [KIN-103](https://informedcrew.atlassian.net/browse/KIN-103) | Save Sabbath day, notification time, and reading plan to Hive — **Done** (#75) | SDD |
| 4 | [KIN-137](https://informedcrew.atlassian.net/browse/KIN-137) | After "No thanks", Home still shows "Sabbath: Sunday" — **Done** (#77) | SDD |
| 5 | [KIN-138](https://informedcrew.atlassian.net/browse/KIN-138) | `version.json` reports the 0.x tag, and a preview reports that latest tag with build number 0 — **Done** | TDD |
| 6 | [KIN-141](https://informedcrew.atlassian.net/browse/KIN-141) | Hide the stubbed Apple and Google sign-in buttons — **Done** | TDD |
| 7 | [KIN-104](https://informedcrew.atlassian.net/browse/KIN-104) | Deploy production from the tagged release to `kindling.informedcrew.com`, separate from the preview alias — **Done**. `PRODUCTION_DEPLOY` is true since 2026-12-18; the host is now `kaiomen.informedcrew.com` | SDD |
| 8 | [KIN-146](https://informedcrew.atlassian.net/browse/KIN-146) | Check the kindling name before go-live — decision is Kaiomen (DECISIONS 2026-12-12) — **Done** | docs |
| 9 | [KIN-149](https://informedcrew.atlassian.net/browse/KIN-149) | Rename Kindling to Kaiomen in user-facing copy (PR A) — **Done** | SDD |
| 10 | [KIN-154](https://informedcrew.atlassian.net/browse/KIN-154) | Decision: host Kaiomen web on Cloudflare at `kaiomen.informedcrew.com` (PR B, part 1) — **Done** (#87) | docs |
| 11 | [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155) | Serve Kaiomen web from Cloudflare: production and per-PR previews (PR B, part 2) — **Done** (#88). Worker `kaiomen-web` behind Cloudflare Access; previews live since 2026-12-18 | SDD |
| 12 | [KIN-156](https://informedcrew.atlassian.net/browse/KIN-156) | Cut over production to `kaiomen.informedcrew.com` (a Worker Custom Domain), with a 301 from `kindling.informedcrew.com`. Resets web guest data, which is stored per address — **Done** (#91). Vercel is retired | TDD |
| — | [KIN-142](https://informedcrew.atlassian.net/browse/KIN-142) | Weekday work-hours rule is in `AGENTS.md`, `CLAUDE.md`, and the decision log — **Done** | docs |
| — | [KIN-160](https://informedcrew.atlassian.net/browse/KIN-160) | The automatic Claude PR review runs at any hour; everything else stays on the work-hours clock — **Done** (#89). No epic | TDD |
| — | [KIN-161](https://informedcrew.atlassian.net/browse/KIN-161) / [KIN-162](https://informedcrew.atlassian.net/browse/KIN-162) | Build the web app once per CI run, and run releases inside `ci.yml` — **Done** (#90, #92). No epic | TDD |
| — | [KIN-163](https://informedcrew.atlassian.net/browse/KIN-163) | Fail the production deploy if an anonymous request reaches the app — **To Do** | — |
| — | [KIN-150](https://informedcrew.atlassian.net/browse/KIN-150) | Rename leftover "Kindling" in test names, a code comment, and a design mock (from the KIN-149 leftover scan) — **Done** (#82) | TDD |
| — | [KIN-153](https://informedcrew.atlassian.net/browse/KIN-153) | Docs: the GitHub repo is now `philga7/kaiomen` — **Done**. No epic | docs |
| — | [KIN-147](https://informedcrew.atlassian.net/browse/KIN-147) | Route onboarding `complete()` through the settings write queue — **Done**. No epic | — |
| — | [KIN-152](https://informedcrew.atlassian.net/browse/KIN-152) | Route storage-persistence and guest-nudge settings writes through the settings write queue — **Done**. No epic | TDD |
| — | [KIN-151](https://informedcrew.atlassian.net/browse/KIN-151) | Native-later: rename iOS `CFBundleName`, macOS `PRODUCT_NAME`, and desktop window titles to Kaiomen — **To Do**. No epic; waits until native builds return | TDD |
| — | [KIN-143](https://informedcrew.atlassian.net/browse/KIN-143) | Unused Firebase messaging, remote config, and analytics packages removed — **Done** | TDD |
| — | [KIN-144](https://informedcrew.atlassian.net/browse/KIN-144) | Drop unused `flutter_local_notifications` — **Backlog** (deferred) | TDD |
| — | [KIN-145](https://informedcrew.atlassian.net/browse/KIN-145) | Web smoke runner pinned to `ubuntu-24.04` — **Done**. No epic today; parent should be [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75), with [KIN-87](https://informedcrew.atlassian.net/browse/KIN-87) and [KIN-128](https://informedcrew.atlassian.net/browse/KIN-128). Unpin once Playwright supports 26.04 | TDD |
| — | [KIN-134](https://informedcrew.atlassian.net/browse/KIN-134) | Light boot-overlay pins — **Done** (no epic) | TDD |

[KIN-67](https://informedcrew.atlassian.net/browse/KIN-67) and [KIN-68](https://informedcrew.atlassian.net/browse/KIN-68) are **Done**. [KIN-157](https://informedcrew.atlassian.net/browse/KIN-157) (pin each saved model's keys) is **To Do**.

Done foundation rows (KIN-19/17/23/16, KIN-70/71, KIN-56/57, KIN-76/77/82/88/90, KIN-13/14, KIN-79/80) live in git history and Jira; the KIN-75 table above is the web-first checklist.

### After the slice / web shell

The accounts, sync and Big Story rows moved to the launch list above. What is left here:

| Order | Key | Summary |
|-------|-----|---------|
| E | [KIN-69](https://informedcrew.atlassian.net/browse/KIN-69) | WEB builder validation hardening — before the asset is regenerated — **To Do** |
| G | [KIN-103](https://informedcrew.atlassian.net/browse/KIN-103) / [KIN-137](https://informedcrew.atlassian.net/browse/KIN-137) | Settings persistence and the "No thanks" rest-day bug — **Done**. The boot overlay should follow the saved theme; [KIN-129](https://informedcrew.atlassian.net/browse/KIN-129) covers the system setting only |

## Sequence (build order)

| Status | Phase | Epic | Key | Notes |
|--------|-------|------|-----|--------|
| Done | UI | Remaining Screens | [KIN-10](https://informedcrew.atlassian.net/browse/KIN-10) | Screen shells + nav; children KIN-51–55 Done |
| **Active** | Platform | Web-first responsive app | [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75) | Flutter web enablement; see table above |
| To Do | 1 — Foundation | Firebase & Security | [KIN-11](https://informedcrew.atlassian.net/browse/KIN-11) | Console + auth providers Done (KIN-56/57). Per-user Firestore rules ([KIN-189](https://informedcrew.atlassian.net/browse/KIN-189)) replaced the deny-all rules ([KIN-58](https://informedcrew.atlassian.net/browse/KIN-58)); Phil published them 2026-12-27. [KIN-59](https://informedcrew.atlassian.net/browse/KIN-59) is native-later |
| To Do | 1 — Foundation | Data Layer | [KIN-1](https://informedcrew.atlassian.net/browse/KIN-1) | Hive (KIN-17 Done) → providers (KIN-16 Done) → streak/XP (KIN-13/14 Done) → Firestore sync ([KIN-190](https://informedcrew.atlassian.net/browse/KIN-190)–[KIN-192](https://informedcrew.atlassian.net/browse/KIN-192) left) |
| To Do | 1 — Foundation | Content Pipeline | [KIN-2](https://informedcrew.atlassian.net/browse/KIN-2) | WEB Bible Done; Big Story launches with 10 reviewed stories ([KIN-197](https://informedcrew.atlassian.net/browse/KIN-197)–[KIN-201](https://informedcrew.atlassian.net/browse/KIN-201)); web load perf [KIN-84](https://informedcrew.atlassian.net/browse/KIN-84) Done |
| **Active** | 2 — Functional MVP | Authentication | [KIN-3](https://informedcrew.atlassian.net/browse/KIN-3) | Guest sign-in is live ([KIN-26](https://informedcrew.atlassian.net/browse/KIN-26)). Google popup is built and hidden ([KIN-25](https://informedcrew.atlassian.net/browse/KIN-25)); [KIN-194](https://informedcrew.atlassian.net/browse/KIN-194)–[KIN-196](https://informedcrew.atlassian.net/browse/KIN-196) left. Apple is native-later ([KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)) |
| Mostly done | 3 | Gamification Logic | [KIN-4](https://informedcrew.atlassian.net/browse/KIN-4) | Grace Reset offer ([KIN-98](https://informedcrew.atlassian.net/browse/KIN-98)), rest message ([KIN-28](https://informedcrew.atlassian.net/browse/KIN-28)) and milestone card ([KIN-159](https://informedcrew.atlassian.net/browse/KIN-159), with [KIN-100](https://informedcrew.atlassian.net/browse/KIN-100)) are Done. [KIN-31](https://informedcrew.atlassian.net/browse/KIN-31) (XP bar animation) is To Do |
| Later | 3 | Notifications | [KIN-5](https://informedcrew.atlassian.net/browse/KIN-5) | Pending web decision KIN-86; the Sabbath rule is [KIN-185](https://informedcrew.atlassian.net/browse/KIN-185), deferred |
| Later | 4 — Polish | Analytics / Lottie / Dark / Icon | [KIN-6](https://informedcrew.atlassian.net/browse/KIN-6)–[KIN-9](https://informedcrew.atlassian.net/browse/KIN-9) | Analytics is Done except [KIN-40](https://informedcrew.atlassian.net/browse/KIN-40). The rest overlap as features land; web icon final via KIN-48; native icon/splash KIN-49/50 |
| **Native-later** | 5 — Ship | Pre-Submission & QA | [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12) | Store/TestFlight path; re-baseline KIN-89 (KIN-59/62/64/65/66, KIN-49/50) |

### Content strategy (locked)

- **Launch with 10 reviewed stories** (Phil, 2026-12-26; DECISIONS), then add more in batches. This is the **vertical slice**, shipped before waiting on GenAI pipeline / theological review for all 50 stories ([KIN-21](https://informedcrew.atlassian.net/browse/KIN-21), [KIN-22](https://informedcrew.atlassian.net/browse/KIN-22)).
- WEB text stays **bundled local JSON** — never fetch from network in MVP. The app loads one book at a time ([KIN-84](https://informedcrew.atlassian.net/browse/KIN-84) Done).
- RevenueCat stays inactive (not in epic scope for MVP); `purchases_flutter` removed from pubspec ([KIN-78](https://informedcrew.atlassian.net/browse/KIN-78)).

## Agent rules of thumb

1. Read this file before inventing a “next ticket” from open To Do alone.
2. Confirm live status with Jira (`statusCategory != Done`); if this file and Jira disagree, **Jira wins** and update this file in the same change set when you learn the board moved.
3. Ship via `/kin-ship-loop`. Mid-epic discoveries → new KIN items, not silent rewrites of Done work.
4. Product invariants stay Hive-first + Firebase behind services ([AGENTS.md](../AGENTS.md), [VISION.md](VISION.md)).
5. Prefer the detailed dependency notes in [kin_post-ui_path.plan.md](plans/kin_post-ui_path.plan.md) when sequencing inside a foundation epic; prefer the KIN-75 table for web-first work.
6. Jira's backlog Rank still lists KIN-75 children below the native-later epics; until Phil re-ranks them, this file's order wins for sequencing (status still comes from Jira).
