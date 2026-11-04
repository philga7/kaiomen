---
name: KIN Post-UI Path
overview: "Kindling's screen inventory is implemented (KIN-10 stories done), but the app is still a wired prototype: no real content assets, no Hive/Firestore persistence, no Firebase Auth, and no gamification logic. The path forward is to close KIN-10 administratively, then execute foundation → functional MVP → polish → ship across the remaining 11 epics."
todos:
  - id: close-kin-10
    content: Transition KIN-10 epic to Done in Jira (all child stories KIN-51–55 complete)
    status: completed
  - id: roadmap-pointer
    content: Keep docs/ROADMAP.md in sync with Jira as the agent “what’s next?” pointer
    status: completed
  - id: phase-1-foundation
    content: "Phase 1: KIN-11 (Firebase), KIN-17/19 (Hive + utils), KIN-23 (WEB Bible), minimal Big Story assets"
    status: pending
  - id: phase-2-mvp
    content: "Phase 2: KIN-1 providers + Firestore sync, KIN-3 auth, wire screens + onboarding gate"
    status: pending
  - id: phase-3-gamification-notif
    content: "Phase 3: KIN-4 gamification UI on providers, KIN-5 notifications with Sabbath rules"
    status: pending
  - id: phase-4-polish
    content: "Phase 4: KIN-6 analytics, KIN-7 Lottie, KIN-8 dark mode, KIN-9 icon/splash"
    status: pending
  - id: phase-5-ship
    content: "Phase 5: KIN-12 full QA, content sign-off, store listings, TestFlight"
    status: pending
isProject: false
---

# KIN Post-UI Evaluation: Path Forward

## Current state (code vs Jira)

### UI: largely complete
All major screens exist in [`lib/`](../../lib/) with Stitch design refs in [`design_refs/`](../../design_refs/):

| Screen | Route | Status |
|--------|-------|--------|
| Home | `/home` | Placeholder data |
| Big Story reader / quiz / completion | `/story/:id`, `/quiz/:id`, `/completion/:id` | Placeholder data |
| Onboarding (Welcome, Commitment, Sabbath) | `/onboarding/*` | Built; **not gated on launch** (`/` → `/home` in [`app_router.dart`](../../lib/core/router/app_router.dart)) |
| Sign-In | `/sign-in` | UI only; [`auth_provider.dart`](../../lib/features/auth/providers/auth_provider.dart) stubs |
| Profile | `/profile` | Placeholder XP/calendar |
| Settings | `/settings` | UI only; Hive TODOs in [`settings_provider.dart`](../../lib/features/settings/providers/settings_provider.dart) |
| Chapter Reader (Discipline) | `/chapter/:book/:chapter` | Hardcoded Mark 5 verses |

### Jira: UI epic done; everything else open
- **54 stories total** — **5 Done** (KIN-51–55 under [KIN-10](https://informedcrew.atlassian.net/browse/KIN-10))
- **49 open** across 11 epics (KIN-1 through KIN-9, KIN-11, KIN-12)
- [KIN-10](https://informedcrew.atlassian.net/browse/KIN-10) epic is **Done**; remaining epics still **To Do**

Agent “what’s next?” pointer: [docs/ROADMAP.md](../ROADMAP.md).

### What is *not* built (critical gaps)

```mermaid
flowchart TD
  subgraph done [Built]
    UI[Screen shells + navigation]
    Theme[AppTheme light/dark]
    FirebaseInit[Firebase.initializeApp in main]
    HiveInit[Hive.initFlutter only]
  end
  subgraph missing [Not built]
    Services[lib/core/services/*]
    HiveBoxes[Hive adapters + boxes]
    Content[assets/content JSON]
    Providers[Streak/XP/BigStory/Discipline providers]
    Auth[Apple/Google/Guest via AuthService]
    Sync[Firestore offline-first sync]
    Notif[Local notifications + FCM]
    Analytics[Firebase Analytics events]
    OnboardingGate[First-run routing]
  end
  UI --> missing
```

- **No [`lib/core/services/`](../../lib/core/services/)** — violates project rule ("never access Firebase from widgets"). Auth/settings/discipline stubs live in feature providers with TODOs.
- **No bundled content** — `pubspec.yaml` declares `assets/content/big_story/` and `assets/animations/` but the repo has **no asset files**. All scripture/story text is inline placeholders.
- **Hive** initialized in [`main.dart`](../../lib/main.dart) but no schema, adapters, or read/write ([KIN-17](https://informedcrew.atlassian.net/browse/KIN-17)).
- **Gamification** is visual only — Home/Profile show static streak/XP; no StreakProvider/XPProvider ([KIN-13](https://informedcrew.atlassian.net/browse/KIN-13), [KIN-14](https://informedcrew.atlassian.net/browse/KIN-14)).
- **Lottie** dependency present; completion screen has explicit TODO for confetti ([`completion_screen.dart`](../../lib/features/big_story/screens/completion_screen.dart)).

**Verdict:** UI scaffolding is complete enough to stop screen-building. The product is **not** feature-complete — it is a **navigable prototype** awaiting data, auth, persistence, and business logic.

---

## Recommended epic sequence

Prioritize **making one vertical slice real** (read Mark 5 → mark read → see streak/XP update → persist offline) before polish and store submission.

### Phase 1 — Foundation (parallel tracks)

| Priority | Epic | Stories | Why first |
|----------|------|---------|-----------|
| 1a | [KIN-11](https://informedcrew.atlassian.net/browse/KIN-11) Firebase & Security | KIN-56–59 | Unblocks Auth, Firestore rules, push/APNs |
| 1b | [KIN-1](https://informedcrew.atlassian.net/browse/KIN-1) Data Layer | KIN-17, KIN-19 first; then KIN-13–16, KIN-18 | Core architecture; everything else hangs here |
| 1c | [KIN-2](https://informedcrew.atlassian.net/browse/KIN-2) Content | KIN-23 (WEB Bible) + minimal Big Story slice | Unblocks real chapter reader; KIN-20–22 is the long pole for full Big Story |

**Suggested KIN-1 order inside the epic:**
1. [KIN-19](https://informedcrew.atlassian.net/browse/KIN-19) — `XPCalculator`, `DateUtils` (pure Dart, no deps)
2. [KIN-17](https://informedcrew.atlassian.net/browse/KIN-17) — Hive models/adapters (`settings`, `stats`, progress)
3. [KIN-13](https://informedcrew.atlassian.net/browse/KIN-13) / [KIN-14](https://informedcrew.atlassian.net/browse/KIN-14) — Streak + XP providers
4. [KIN-16](https://informedcrew.atlassian.net/browse/KIN-16) / [KIN-15](https://informedcrew.atlassian.net/browse/KIN-15) — Discipline + Big Story providers
5. [KIN-18](https://informedcrew.atlassian.net/browse/KIN-18) — Firestore sync (async, non-blocking UI)

**Content strategy:** Ship a **vertical slice** with Mark + a few Big Story units before waiting on [KIN-21](https://informedcrew.atlassian.net/browse/KIN-21) GenAI pipeline and [KIN-22](https://informedcrew.atlassian.net/browse/KIN-22) theological review for all 50 stories.

### Phase 2 — Functional MVP (wire UI to real behavior)

| Epic | Stories | Delivers |
|------|---------|----------|
| [KIN-3](https://informedcrew.atlassian.net/browse/KIN-3) Auth | KIN-24–27 | `AuthService` + wire [`auth_provider`](../../lib/features/auth/providers/auth_provider.dart); guest → upgrade path |
| KIN-1 (continuation) | Wire providers into screens | Replace `_HomePlaceholder`, `_ProfilePlaceholder`, etc. |
| App routing (implicit gap) | — | First launch → onboarding; settings persist; sign-in optional but sync-ready |

**Integration targets:**
- [`chapter_reader_screen.dart`](../../lib/features/discipline/screens/chapter_reader_screen.dart) → `DisciplineProvider` + WEB JSON loader
- [`story_reader_screen.dart`](../../lib/features/big_story/screens/story_reader_screen.dart) / quiz / completion → `BigStoryProvider`
- [`home_screen.dart`](../../lib/features/gamification/screens/home_screen.dart) / [`profile_screen.dart`](../../lib/features/gamification/screens/profile_screen.dart) → `StreakProvider` + `XPProvider`
- [`settings_provider.dart`](../../lib/features/settings/providers/settings_provider.dart) → Hive + Firestore `users/{uid}/settings`

### Phase 3 — Gamification depth + notifications

| Epic | Notes |
|------|-------|
| [KIN-4](https://informedcrew.atlassian.net/browse/KIN-4) Gamification Logic | **Overlaps KIN-1** — KIN-28–31 are UI/celebration layers on top of KIN-13/14. Do provider logic first, then Sabbath Mode UI, Grace Reset, milestone celebrations, XP bar animation |
| [KIN-5](https://informedcrew.atlassian.net/browse/KIN-5) Notifications | Depends on settings (`notification_time`, `sabbath_day`) and streak logic; [KIN-33](https://informedcrew.atlassian.net/browse/KIN-33) Sabbath suppression is a product rule |

### Phase 4 — Polish (can overlap Phase 3)

| Epic | When |
|------|------|
| [KIN-6](https://informedcrew.atlassian.net/browse/KIN-6) Analytics | Sprinkle during Phase 2–3 as features land; verify in dashboard before ship |
| [KIN-7](https://informedcrew.atlassian.net/browse/KIN-7) Lottie & micro-interactions | After core flows work (quiz selection, completion confetti, unlock shimmer) |
| [KIN-8](https://informedcrew.atlassian.net/browse/KIN-8) Dark mode QA | Theme toggle exists; needs full-screen pass ([KIN-46](https://informedcrew.atlassian.net/browse/KIN-46), [KIN-47](https://informedcrew.atlassian.net/browse/KIN-47)) |
| [KIN-9](https://informedcrew.atlassian.net/browse/KIN-9) Icon & splash | `flutter_launcher_icons` / `flutter_native_splash` already in dev_dependencies |

### Phase 5 — Ship

| Epic | Gate |
|------|------|
| [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12) Pre-Submission & QA | Offline QA, Sabbath/Grace QA, Sign in with Apple on device, content sign-off ([KIN-63](https://informedcrew.atlassian.net/browse/KIN-63)), store listings, TestFlight |

Do **not** start KIN-12 until Phases 1–2 are substantially complete — QA on placeholder data has limited value.

---

## Dependency diagram (simplified)

```mermaid
flowchart LR
  KIN11[KIN-11 Firebase config]
  KIN17[KIN-17 Hive]
  KIN2[KIN-2 Content]
  KIN1[KIN-1 Providers + sync]
  KIN3[KIN-3 Auth]
  KIN4[KIN-4 Gamification UI]
  KIN5[KIN-5 Notifications]
  KIN6[KIN-6 Analytics]
  KIN7[KIN-7 Lottie]
  KIN8[KIN-8 Dark mode]
  KIN9[KIN-9 Brand assets]
  KIN12[KIN-12 QA + ship]

  KIN11 --> KIN3
  KIN11 --> KIN1
  KIN17 --> KIN1
  KIN2 --> KIN1
  KIN1 --> KIN4
  KIN1 --> KIN5
  KIN3 --> KIN1
  KIN1 --> KIN6
  KIN4 --> KIN7
  KIN8 --> KIN12
  KIN9 --> KIN12
  KIN5 --> KIN12
  KIN6 --> KIN12
```

---

## What to defer or consolidate

- **KIN-10** — Close epic; no more screen work unless product scope changes.
- **KIN-4 vs KIN-1** — Treat KIN-13/14/16 as source of truth for streak/XP/discipline math; KIN-28–31 as presentation layer. Avoid duplicating logic in both.
- **KIN-21 + KIN-22** — Parallel content workstream; does not block engineering if you vertical-slice with existing/finalized stories first.
- **RevenueCat** (`purchases_flutter` in pubspec) — Not in Jira epics; keep inactive per MVP scope.

---

## Suggested next tickets

Canonical agent order lives in [docs/ROADMAP.md](../ROADMAP.md) (start **KIN-19**). Live summary:

1. **KIN-19** — `XPCalculator` + `DateUtils` (Sabbath/grace date math)
2. **KIN-17** — Hive schema + adapters for settings/stats/progress
3. **KIN-23** — Bundle WEB Bible JSON; load in chapter reader
4. **KIN-56 + KIN-57** — Firebase console + auth providers (in parallel with Hive)
5. **KIN-16** — DisciplineProvider + wire chapter reader

Then: **KIN-13/14** streak/XP; **KIN-24–26** auth; **onboarding gate** in router.

---

## Success criteria for "MVP ready for TestFlight"

- First-time user completes onboarding → home with real settings persisted
- Big Story: at least one full story (read → quiz → completion) from JSON assets
- Discipline: current chapter from WEB JSON; mark-as-read updates progress
- Streak/XP on Home and Profile reflect real activity (Hive first, Firestore sync async)
- Guest or Apple/Google sign-in works; settings sync when signed in
- Daily reminder fires at configured time; **no** notification on Sabbath day
- Dark mode pass + app icon/splash + basic analytics events
- Offline read works; no blocking Firestore reads on UI thread

This aligns with [KIN-12](https://informedcrew.atlassian.net/browse/KIN-12) acceptance criteria and the Technical Spec sections referenced across epics.
