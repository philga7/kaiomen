# Kindling decisions

Short record of product/engineering choices that agents and humans should not rediscover from chat. Newest first. When a decision changes, update this file in the same change set as Jira/ROADMAP.

---

## 2026-10-23 — Branded Flutter web shell with interim icons

**Status:** Accepted  
**Jira:** [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)); relates [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48)

### Context

The Flutter default `web/` shell still said “A new Flutter project.” and used the stock blue `#0175C2` chrome. [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48) (final 1024×1024 app icon) is still To Do. Native launcher/splash generation stays on [KIN-49](https://informedcrew.atlassian.net/browse/KIN-49) / [KIN-50](https://informedcrew.atlassian.net/browse/KIN-50) (native-later).

### Decision

1. Brand `web/index.html` and `web/manifest.json` with the Kindling name, product description, parchment background `#F7F6F2`, and amber theme-color `#C17D3C` from `AppColors`.
2. Show an HTML loading screen (`#kindling-boot`) before Flutter’s first frame; fade it out after `runApp`.
3. Ship **interim** PWA icons (favicon, 192/512, maskable, apple-touch-icon) generated from `assets/brand/kindling-mark-interim.*` until KIN-48 delivers the final mark. Source files live in the repo; note the interim on KIN-48.
4. Keep this ticket **web-only** — do not run `flutter_launcher_icons` / `flutter_native_splash` for iOS/Android here.

### Consequences

- Add-to-Home-Screen / Safari install metadata is present for the web MVP.
- Replacing the interim mark is a KIN-48 deliverable (regenerate `web/icons/*` and favicon from the final 1024).

---

## 2026-10-23 — Web plugin inventory; RevenueCat removed from MVP

**Status:** Accepted  
**Jira:** [KIN-78](https://informedcrew.atlassian.net/browse/KIN-78) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

Flutter web is the primary ship target ([KIN-82](https://informedcrew.atlassian.net/browse/KIN-82)). Dependencies must compile for web; runtime calls must not throw on boot or first navigation. `lib/` had no imports of several mobile-oriented plugins, and RevenueCat was listed in `pubspec.yaml` but unused.

### Plugin inventory (web audit, 2026-10-23)

| Package | Status | Notes |
| --- | --- | --- |
| `firebase_core` | web-supported | Boot in `main.dart`; options in `lib/firebase_options.dart` ([KIN-77](https://informedcrew.atlassian.net/browse/KIN-77)). Manual Chrome boot remains the Firebase proof until broader browser smoke ([KIN-87](https://informedcrew.atlassian.net/browse/KIN-87)). |
| `firebase_auth` | web-supported | Used via `lib/core/services/` when auth ships; no boot-time init today. |
| `cloud_firestore` | web-supported | Async sync behind services; Hive-first UI. |
| `firebase_messaging` | web-supported | FCM / Web Push when notifications ship; not invoked at app startup today. |
| `firebase_analytics` | web-supported | Service-layer only. |
| `firebase_remote_config` | web-supported | Service-layer only. |
| `hive` / `hive_flutter` | web-supported | `Hive.initFlutter()` uses IndexedDB on web; Chrome-platform test covers init + R/W ([KIN-85](https://informedcrew.atlassian.net/browse/KIN-85) owns reload/durability follow-up). |
| `path_provider` | web-supported | Transitive / future file paths; no `lib/` boot dependency today. |
| `flutter_local_notifications` | deferred | Not imported in `lib/`; web notification strategy → [KIN-86](https://informedcrew.atlassian.net/browse/KIN-86). |
| `sign_in_with_apple` | deferred | Not imported in `lib/`; first-use guards when auth UI lands → [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)–[KIN-27](https://informedcrew.atlassian.net/browse/KIN-27). |
| `google_sign_in` | deferred | Same as Apple; auth epic. |
| `purchases_flutter` | removed | **Removed from `pubspec.yaml`.** RevenueCat inactive for MVP; nothing in `lib/` referenced it. Re-add only when monetization is scoped. |
| `flutter_native_splash` | deferred | Dev dependency; native splash generation → [KIN-50](https://informedcrew.atlassian.net/browse/KIN-50). Web shell loading UI → [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81). |
| `flutter_launcher_icons` | deferred | Dev dependency; store icons → [KIN-49](https://informedcrew.atlassian.net/browse/KIN-49). Interim web icons → [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) / [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48). |

### Decision

1. **Remove `purchases_flutter`** from dependencies; record RevenueCat as out of MVP scope until a monetization ticket exists.
2. **No new `kIsWeb` runtime guards** in this audit: release web already compiles ([KIN-82](https://informedcrew.atlassian.net/browse/KIN-82)), Chrome boot with Firebase succeeds manually ([KIN-77](https://informedcrew.atlassian.net/browse/KIN-77)), and unused plugins are not invoked at startup (compile-time presence only).
3. **Regression:** Chrome-platform test for `Hive.initFlutter()` + `LocalStoreService` read/write; Firebase boot stays manual in the PR test plan.

### Consequences

- Guards are added only when a proven web failure appears (conditional import or targeted no-op), preserving mobile paths for native-later.
- Follow-ups stay on their tickets: notifications ([KIN-86](https://informedcrew.atlassian.net/browse/KIN-86)), auth plugins ([KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)–[KIN-27](https://informedcrew.atlassian.net/browse/KIN-27)), Hive durability notes ([KIN-85](https://informedcrew.atlassian.net/browse/KIN-85)), native splash/icons ([KIN-49](https://informedcrew.atlassian.net/browse/KIN-49)/[KIN-50](https://informedcrew.atlassian.net/browse/KIN-50)).

---

## 2026-10-22 — Firebase stays the backend; Vercel hosts the web app

**Status:** Accepted (Phil, 2026-10-22)  
**Jira:** [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The web-first plan assumed Firebase Hosting with preview channels. Kindling needs a backend for accounts, sync, push, analytics and feature flags, and somewhere to serve the Flutter web build with a preview per PR. Phil also runs a Docker VPS.

### Decision

1. **Firebase stays the backend:** Auth, Firestore, FCM / Web Push, Analytics and Remote Config. It is already wired behind `lib/core/services/`, the free tier covers MVP traffic, and the app is Hive-first, so the server-side surface is small (sync, sign-in, push).
2. **Vercel hosts the Flutter web app**, replacing Firebase Hosting, with a preview deployment per PR.
3. **GitHub Actions builds; Vercel only serves.** A workflow runs `flutter build web --release` with the same pinned Flutter version as CI, then deploys the prebuilt output with the Vercel CLI. Vercel's own Git builds are off. `VERCEL_TOKEN`, `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` are GitHub secrets, never committed.
4. **Previews before production.** PR previews may ship before [KIN-58](https://informedcrew.atlassian.net/browse/KIN-58) only behind Vercel's login protection (Deployment Protection), so they are never public. Production deploys stay blocked until the Firestore security rules (KIN-58) land.
5. **Auth domains.** Firebase Auth authorized domains do not accept wildcards, and every Vercel preview gets a unique URL. The deploy job aliases each preview to one stable preview domain. Only that alias and the production domain go on the authorized domains list ([KIN-57](https://informedcrew.atlassian.net/browse/KIN-57)). Raw preview URLs support guest (anonymous) sign-in only.
6. **The VPS is optional, not a dependency.** It is reserved for future server-side work Firebase doesn't cover; none is planned.

### Consequences

- [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83) becomes "Deploy Flutter web to Vercel". The production domain (`*.vercel.app` or a custom domain) is decided under [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94).
- `firebase.json` gets no `hosting` block; Firebase deploys stay limited to rules and console config.
- CI's compile check ([KIN-82](https://informedcrew.atlassian.net/browse/KIN-82)) and the deploy build use the same Flutter version, so a green PR builds the same output that ships.

### Rejected alternatives

- Firebase Hosting: it would work, but Phil prefers Vercel for hosting and PR previews.
- Vercel's Git integration running the Flutter build: Flutter isn't on Vercel's build image, and the version could drift from CI.
- Moving the backend to the VPS: more to operate, with no feature Firebase lacks today.

---

## 2026-10-22 — Ship loop: multi-ticket PRs and the Claude review gate

**Status:** Accepted  
**Jira:** [KIN-88](https://informedcrew.atlassian.net/browse/KIN-88)

### Context

Related KIN tickets often ship together, but the ship loop assumed one ticket per PR with a squash merge. Squashing several tickets into one subject hides all but one from semantic-release. PRs were also being called ready before the automatic Claude Code review had run, and decision changes were not always reflected in the docs.

### Decision

1. A PR may ship several KIN tickets the user named together. Each ticket gets exactly one Conventional Commit, and the PR title names every key.
2. Multi-ticket PRs rebase-merge; single-ticket PRs squash-merge.
3. After a PR is opened, the automatic Claude Code review runs and its findings are resolved before the PR is called ready. Agents never merge without Phil's ship request.
4. When a ship changes a decision, `DECISIONS.md` (and `VISION.md` if direction changes) is updated in the same PR.

### Consequences

- [CONTRIBUTING.md](../CONTRIBUTING.md) documents the rebase rule.
- The review gate depends on the Claude review workflow being on `main` ([KIN-90](https://informedcrew.atlassian.net/browse/KIN-90)).

---

## 2026-10-22 — CI compiles the web release on every PR

**Status:** Accepted  
**Jira:** [KIN-82](https://informedcrew.atlassian.net/browse/KIN-82)

### Context

Flutter web is the primary target, but CI only analyzed and tested. A native-only plugin or a web-incompatible import could land without anyone noticing until a manual web build.

### Decision

1. The **KIN analyze & test (Flutter)** job runs `flutter build web --release` after `flutter test`.
2. A failed web build fails the job. No `continue-on-error`; if a plugin breaks the web build, fix it or track it (e.g. [KIN-78](https://informedcrew.atlassian.net/browse/KIN-78)) rather than hiding it.
3. Build only: no artifact upload and no deploy. Hosting and PR previews are [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83), after security rules ([KIN-58](https://informedcrew.atlassian.net/browse/KIN-58)).

### Consequences

- Every PR proves the web target compiles in release mode. A successful compile does not prove the app boots. Firebase web options landed in [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77), and the boot is checked by hand until browser smoke tests land ([KIN-87](https://informedcrew.atlassian.net/browse/KIN-87)).
- A local release web build takes about 30 seconds; on CI the step takes about a minute (57 seconds on the first run).

---

## 2026-10-22 — Claude Code reviews pull requests before Phil ships

**Status:** Accepted  
**Jira:** [KIN-90](https://informedcrew.atlassian.net/browse/KIN-90) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

PRs reached squash-merge with only CI (`flutter analyze --fatal-infos`, `flutter test`) as a gate. Kindling's invariants (Hive-first, Firebase behind services, Sabbath, no v1 social) and the KIN ship loop need a reviewer that reads every PR against them before Phil decides to ship.

### Decision

1. `CLAUDE.md` "When reviewing a PR" is the review contract.
2. `.github/workflows/claude-review.yml` runs `anthropics/claude-code-action@v1` on `pull_request` opened / synchronize / reopened / ready_for_review (draft PRs are skipped) and on `@claude` mentions in pull request conversation and review comments.
3. Auth is `claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}` only — a repo secret, never committed.
4. The model is pinned to `claude-sonnet-5-5` via `claude_args --model`.
5. Both jobs only comment: the automatic review and `@claude` mentions (a question-and-answer path) never approve, merge, push, or commit. Both jobs share the same `--allowedTools` and `--disallowedTools`; the review prompt also forbids it.
6. A push to the PR re-runs the review.

Ship order: open PR → automatic Claude Code review → resolve findings (re-review runs on push) → Phil's ship request → squash-merge (rebase-merge for multi-ticket PRs) with CI green → Jira Done → ROADMAP. **Never merge without Phil's ship request.**

### Consequences

- The action only reviews once the workflow exists on `main`, so the PR that introduces it is not reviewed; later PRs are.
- `kin-ship-loop` gains the review step under [KIN-88](https://informedcrew.atlassian.net/browse/KIN-88).

---

## 2026-10-20 — Web-first on Flutter web (no rewrite)

**Status:** Accepted  
**Jira:** [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75) (epic), docs baseline [KIN-76](https://informedcrew.atlassian.net/browse/KIN-76)

### Context

Kindling was planned as a native iOS/Android Flutter app. The preferred go-to-market is now a **responsive mobile-browser** experience with desktop browser support.

### Decision

1. Stay on **Flutter** and ship **Flutter web** as the primary target.
2. **No rewrite** — reuse existing `lib/` feature-first / Riverpod / GoRouter / Hive architecture.
3. Treat App Store / Play / TestFlight work as **native-later** (re-baseline under [KIN-89](https://informedcrew.atlassian.net/browse/KIN-89)).
4. Public web deploy waits on Firestore security rules ([KIN-58](https://informedcrew.atlassian.net/browse/KIN-58)) and Hosting ([KIN-83](https://informedcrew.atlassian.net/browse/KIN-83)).
5. Hardening that was gated on “before TestFlight” is gated on **before the first public web deploy** (KIN-67/68/73 comments).

### Consequences

- Firebase needs a **web** app + authorised domains ([KIN-77](https://informedcrew.atlassian.net/browse/KIN-77), KIN-56/57).
- Native-only plugins need web guards ([KIN-78](https://informedcrew.atlassian.net/browse/KIN-78)).
- Auth on web uses popup/redirect; guest→account upgrade is the main durability guard ([KIN-85](https://informedcrew.atlassian.net/browse/KIN-85), KIN-24–27).
- Notifications on web are an open decision (Web Push vs defer): [KIN-86](https://informedcrew.atlassian.net/browse/KIN-86).
- Vision narrative: [VISION.md](VISION.md). Ordering: [ROADMAP.md](ROADMAP.md).

### Rejected alternatives

- Rewrite in React/Next (or similar) — discarded; Flutter web reuses the existing app.
- Stay native-first for MVP — discarded; web-first is the current product path.
