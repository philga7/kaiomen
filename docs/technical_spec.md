# Technical Specification — Bible Reading App (MVP)
## Cursor Development Brief v1.0

This document is the authoritative technical brief for the MVP build. It is written to be used directly as context in Cursor — paste the relevant sections into your `.cursorrules` file and reference this document in prompts when generating code.

---

## 1. Project Overview

A gamified Bible reading app for iOS and Android targeting unchurched users with no prior Biblical background. Inspired by Duolingo's habit-formation mechanics applied to daily scripture engagement.

**Two core tracks:**
- **The Big Story** — 50 curated stories from Genesis to Revelation, Mark-first, sequentially unlocked, with comprehension questions and GenAI-modernized commentary
- **The Discipline** — Daily chapter-by-chapter reading with streak tracking, XP, and Sabbath Mode

**Design philosophy:** Curious, not devotional. The tone is "this is one of the most important texts in human history" — not preachy. Every friction point between the user and the first session is eliminated.

---

## 2. Tech Stack

| Layer | Technology | Notes |
|---|---|---|
| Framework | Flutter (Dart) | Single codebase for iOS + Android |
| IDE | Cursor + Xcode | Cursor for all Dart/Flutter; Xcode for capabilities, signing, TestFlight |
| State management | Riverpod (flutter_riverpod) | Modern, testable, Cursor-friendly |
| Navigation | GoRouter | Declarative routing with deep link support |
| Local database | Hive | Fast local storage for offline progress |
| Cloud database | Cloud Firestore | User progress sync across devices |
| Authentication | Firebase Auth | Sign in with Apple (required by App Store) + Google Sign-In |
| Notifications | flutter_local_notifications + firebase_messaging | Local scheduled reminders + push for future server-sent content |
| Analytics | Firebase Analytics | Wired to all key user events from day one |
| Animations | Lottie (lottie-flutter) | Streak celebrations, XP gains, story completions |
| Content | Bundled local assets (JSON) | WEB Bible text; all 50 Big Story units; no network needed to read |
| Remote config | Firebase Remote Config | Toggle features, update content metadata without App Store release |
| In-app purchases | revenue_cat (RevenueCat) | Future-proofing; not active in MVP |
| Icons | flutter_launcher_icons | Generates all required icon sizes from one source image |
| Splash screen | flutter_native_splash | Handles both platforms from one config |

---

## 3. Architecture

### Pattern: Feature-First with Riverpod

```
lib/
├── main.dart
├── app.dart                        ← MaterialApp + GoRouter + ProviderScope
├── core/
│   ├── theme/
│   │   ├── app_theme.dart          ← Light + dark ThemeData
│   │   └── app_colors.dart         ← Color constants
│   ├── router/
│   │   └── app_router.dart         ← GoRouter configuration
│   ├── services/
│   │   ├── analytics_service.dart  ← Firebase Analytics wrapper
│   │   ├── notification_service.dart ← Local notifications + FCM
│   │   └── auth_service.dart       ← Firebase Auth wrapper
│   └── utils/
│       ├── date_utils.dart         ← Sabbath Mode date logic
│       └── xp_calculator.dart      ← XP award logic
├── features/
│   ├── onboarding/
│   │   ├── screens/
│   │   └── providers/
│   ├── big_story/
│   │   ├── screens/
│   │   │   ├── big_story_home_screen.dart
│   │   │   ├── story_reader_screen.dart
│   │   │   └── story_quiz_screen.dart
│   │   ├── providers/
│   │   │   └── big_story_provider.dart
│   │   └── models/
│   │       └── story_unit.dart
│   ├── discipline/
│   │   ├── screens/
│   │   │   ├── discipline_home_screen.dart
│   │   │   └── chapter_reader_screen.dart
│   │   ├── providers/
│   │   │   └── discipline_provider.dart
│   │   └── models/
│   │       └── reading_plan.dart
│   ├── gamification/
│   │   ├── providers/
│   │   │   ├── streak_provider.dart
│   │   │   └── xp_provider.dart
│   │   ├── widgets/
│   │   │   ├── streak_badge.dart
│   │   │   ├── xp_progress_bar.dart
│   │   │   └── celebration_overlay.dart
│   │   └── models/
│   │       └── user_stats.dart
│   ├── settings/
│   │   ├── screens/
│   │   │   └── settings_screen.dart
│   │   └── providers/
│   │       └── settings_provider.dart
│   └── auth/
│       ├── screens/
│       │   └── sign_in_screen.dart
│       └── providers/
│           └── auth_provider.dart
├── shared/
│   ├── widgets/
│   │   ├── app_button.dart
│   │   ├── app_card.dart
│   │   └── passage_text.dart       ← WEB scripture renderer
│   └── models/
│       └── user_profile.dart
└── assets/
    ├── content/
    │   ├── big_story/
    │   │   ├── story_001_mark_arrival.json
    │   │   └── ... (50 story JSON files)
    │   └── discipline/
    │       └── web_bible.json       ← Full WEB text, structured by book/chapter
    ├── animations/
    │   ├── streak_fire.json         ← Lottie
    │   ├── xp_burst.json            ← Lottie
    │   └── story_complete.json      ← Lottie
    └── fonts/
```

### State Management Rules (for Cursor prompts)
- All state lives in Riverpod providers — never in widget `setState` except for ephemeral UI state (e.g., button press animation)
- Use `AsyncNotifierProvider` for anything that touches Firebase
- Use `NotifierProvider` for synchronous local state (XP, streak display)
- Use `StreamProvider` for real-time Firestore listeners (user profile)
- Never access Firebase directly from widgets — always through a service class

---

## 4. Data Model

### Firestore Structure

```
users/{uid}/
  profile:
    display_name: String
    created_at: Timestamp
    sign_in_method: "apple" | "google" | "anonymous"

  stats:
    streak_count: int             ← Current streak in days
    longest_streak: int
    total_xp: int
    last_read_date: String        ← ISO date "2026-04-09" (not Timestamp — avoids timezone bugs)
    grace_resets_used: int        ← Lifetime count of Grace Resets

  settings:
    sabbath_day: int              ← 0=Sunday, 1=Monday ... 6=Saturday; -1=disabled
    notification_enabled: bool
    notification_time: String     ← "07:00" (24hr, user's local time)
    theme: "system" | "light" | "dark"
    notification_tone: "gentle" | "standard"

  big_story_progress:
    current_story_index: int      ← 0-based; 0 = not started
    completed_stories: List<int>  ← [0, 1, 2, ...]
    quiz_scores: Map<int, int>    ← { story_index: score (0-2) }

  discipline_progress:
    active_plan: "canonical" | "chronological"
    current_book: String          ← e.g. "Mark"
    current_chapter: int
    completed_chapters: List<String> ← ["Mark_1", "Mark_2", ...]
```

### Local Storage (Hive) — Offline-First

Mirror the Firestore `stats`, `settings`, and progress structures in Hive. Sync strategy:
- **Read:** Hive first (instant), then Firestore in background (update if newer)
- **Write:** Hive immediately (never block the user), then Firestore async
- **Conflict resolution:** Last-write-wins on `last_read_date`; take the higher value for `streak_count` and `total_xp`

### Content JSON Schema (Big Story)

Each of the 50 story units is a separate JSON file in `assets/content/big_story/`:

```json
{
  "id": 1,
  "title": "The Arrival",
  "subtitle": "Mark 1:1–20",
  "part": 1,
  "part_label": "The Protagonist",
  "reference_book": "Mark",
  "reference_start_chapter": 1,
  "reference_start_verse": 1,
  "reference_end_chapter": 1,
  "reference_end_verse": 20,
  "context_card": "Before the backstory, meet the protagonist. Mark's Gospel was written for people who had never heard of Jesus — people exactly like you.",
  "so_what_bridge": "Every story you're about to read for the next 46 sessions is backstory for this moment.",
  "passage_text": "The beginning of the Good News of Jesus Christ, the Son of God...",
  "commentary_source": "Wesley NT Notes",
  "comprehension_questions": [
    {
      "question": "What came down on Jesus when he was baptized?",
      "options": ["A dove", "Fire", "A cloud", "An angel"],
      "correct_index": 0
    },
    {
      "question": "What did Jesus say when he called Simon and Andrew?",
      "options": [
        "Follow me, and I will make you fishers of men",
        "Leave your nets and come with me",
        "Your sins are forgiven",
        "The kingdom of God is near"
      ],
      "correct_index": 0
    }
  ],
  "xp_award": 50,
  "estimated_minutes": 5
}
```

---

## 5. Feature Specifications

### 5.1 Onboarding

A 3-screen onboarding flow shown on first launch only:

1. **Welcome screen** — App name, tagline ("The Bible. One story at a time."), "Get Started" button
2. **Commitment screen** — "How much time do you have each day?" with options: 5 min / 10 min / 15 min+. This sets the default notification content but does NOT gate access to any feature.
3. **Sabbath screen** — "Would you like a rest day? Pick a day and your streak will never penalize you for taking it." Day picker (Sun–Sat) + "No thanks" option.

After onboarding: prompt Sign in with Apple / Google. Offer "Continue as guest" — guest users get full access; account required only for cross-device sync.

### 5.2 The Big Story Track

**Home screen:** A vertical list of story cards, grouped by Part (1–4). Locked stories show a padlock icon. The current story is visually highlighted. Completed stories show a checkmark + the user's quiz score (✓✓ = 2/2, ✓ = 1/2).

**Story reader flow:**
1. Context card (full screen, swipe to continue)
2. Passage text screen — WEB text, comfortable reading typography, no time pressure
3. "What just happened?" summary — 3–5 sentences (AI-modernized Clarke/Wesley, human-reviewed)
4. Quiz screen — 2 questions, each with 4 options. No lives/hearts. Wrong answers show the correct answer with a brief explanation. No penalty for wrong answers — presence, not performance, is the primary metric.
5. Completion screen — XP awarded, streak updated, Lottie celebration animation, "Next Story" button

**Unlock logic:** Stories unlock sequentially. Story N+1 unlocks immediately upon completing Story N's quiz (any score).

**XP awards:**
- Complete a story session: 50 XP
- Perfect quiz score (2/2): +25 bonus XP
- First story of the day: +10 streak bonus XP

### 5.3 The Discipline Track

**Home screen:** Current reading plan name, today's chapter with an estimated reading time, streak counter, a calendar view showing the past 30 days (green = read, grey = missed, gold = Sabbath day).

**Chapter reader:** Full WEB chapter text. Simple scrollable view. A floating "Mark as Read" button appears after the user has scrolled past 80% of the passage. Tapping it awards XP and updates the streak.

**Reading plans (MVP — canonical only; chronological added in v2):**
- Canonical: Genesis → Revelation, one chapter per session
- User can manually navigate to any chapter (not locked to sequential)

**XP awards:**
- Mark a chapter as read: 30 XP
- First read of the day: +10 streak bonus XP

### 5.4 Streak & XP System

**Streak rules:**
- A day counts if the user completes at least one session (Big Story OR Discipline) before midnight in their local timezone
- Sabbath day: streak is preserved automatically regardless of activity; the day renders as a gold rest icon in the calendar
- Grace Reset: if a user misses exactly one day (not a Sabbath), they may invoke a Grace Reset to preserve their streak. No purchase required. No limit on lifetime uses, but track `grace_resets_used` in Firestore for analytics. In-app message: *"Grace is free. Your streak is preserved. The story continues."*
- After two or more consecutive missed days (excluding Sabbath): streak resets to 0. No guilt message. Simple counter reset. The app is there when they come back.

**XP levels (v1 — simple tier system):**
```
0–499 XP:      Seeker
500–1,499 XP:  Sojourner
1,500–3,999 XP: Pilgrim
4,000–9,999 XP: Disciple
10,000+ XP:    Servant
```
Level names are intentionally non-competitive and theologically warm. Display current level + progress bar toward next level on the home screen.

**Streak milestones with Lottie celebrations:**
- 7 days, 30 days, 100 days, 365 days
- Each milestone triggers a full-screen Lottie overlay (confetti/fire/light burst — contextually themed)
- Milestone badge permanently displayed on the user's profile

### 5.5 Sabbath Mode

Configured during onboarding and editable in Settings. When a day matches the user's chosen Sabbath day:
- No notifications sent that day
- Calendar renders the day in gold with a rest icon (✦)
- Streak counter shows a small pause icon
- If the user *chooses* to read on their Sabbath, it counts normally — Sabbath Mode never blocks reading, only removes the obligation

In-app Sabbath day message (shown if user opens the app on their Sabbath day):
> *"Rest is part of the practice. The story will be here tomorrow."*

User can dismiss and read anyway. No friction beyond the message.

### 5.6 Notifications

**Local notifications (flutter_local_notifications):**
- Daily reading reminder at user-set time (default: 7:00 AM)
- Notification text rotates through a set of 12 non-repetitive, non-guilt messages (e.g., "Today's story is ready.", "Five minutes. That's all it takes.", "The chapter is waiting.")
- Streak milestone notifications: "You've read for 7 days in a row." (celebratory, not urgent)
- No notification on Sabbath day
- No escalating urgency. No guilt. One reminder per day, max.
- If the user has already read that day, suppress the reminder (check Hive before scheduling)

**FCM (firebase_messaging) — wired up but minimal in MVP:**
- Request permission on first launch (after onboarding, not before)
- Store FCM token in Firestore for future server-sent pushes
- No server-sent notifications in MVP

### 5.7 Authentication

**Sign in with Apple** — required by App Store guidelines when any social login is offered [web:155]. Use `sign_in_with_apple` Flutter package.

**Google Sign-In** — `google_sign_in` Flutter package.

**Anonymous / Guest** — `signInAnonymously()` via Firebase Auth. Guest users get full app access. Progress is saved locally in Hive. Prompt to upgrade to a real account at 7-day streak milestone ("Save your progress across devices").

**Account upgrade:** Guest → Apple/Google sign-in links the anonymous account to the real account via `linkWithCredential()` — preserves all progress.

### 5.8 Analytics Events

Wire these Firebase Analytics events from day one:

| Event | Parameters | Trigger |
|---|---|---|
| `onboarding_complete` | `time_minutes`, `sabbath_set` | Onboarding screen 3 completed |
| `story_started` | `story_id`, `story_title` | User taps into a story |
| `story_completed` | `story_id`, `quiz_score` | Completion screen shown |
| `chapter_read` | `book`, `chapter`, `plan` | "Mark as Read" tapped |
| `streak_extended` | `streak_count` | Streak incremented |
| `streak_broken` | `streak_count` | Streak reset to 0 |
| `grace_reset_used` | `streak_count` | Grace Reset invoked |
| `sabbath_day_read` | — | User reads on their Sabbath day |
| `notification_permission_granted` | — | Push permission accepted |
| `sign_in` | `method` | Auth completed |
| `milestone_reached` | `days` | 7/30/100/365 day milestone |

---

## 6. UI / Visual Design

### Design Tokens

```dart
// app_colors.dart
class AppColors {
  // Primary — warm parchment surfaces
  static const background      = Color(0xFFF7F6F2);
  static const surface         = Color(0xFFF9F8F5);
  static const surfaceOffset   = Color(0xFFF3F0EC);

  // Text
  static const textPrimary     = Color(0xFF28251D);
  static const textMuted       = Color(0xFF7A7974);
  static const textFaint       = Color(0xFFBAB9B4);

  // Accent — Wesleyan warmth: deep amber/gold primary, not tech-blue
  static const primary         = Color(0xFFC17D3C);  // warm amber
  static const primaryHover    = Color(0xFF9E6228);
  static const primaryHighlight= Color(0xFFEEDDC8);

  // Gamification
  static const streakFire      = Color(0xFFFF6B35);  // streak counter
  static const xpGold          = Color(0xFFD4A017);  // XP and level
  static const sabbathGold     = Color(0xFFE8C94F);  // rest day
  static const successGreen    = Color(0xFF437A22);  // correct answer

  // Dark mode equivalents defined in ThemeData
}
```

**Typography:** Use `Lora` (serif, Google Fonts) for passage text and story titles — signals scripture without being stiff. Use `Inter` (sans-serif, Google Fonts) for UI chrome, buttons, and labels.

**Tone:** Warm, not sterile. Parchment-adjacent surfaces, amber accent. Duolingo-style bounce on XP gain and streak update. Nothing electric or neon.

### Key UI Patterns

- **No hearts/lives.** Comprehension checks have no penalty. Wrong answers educate, not punish.
- **No leaderboards in MVP.** Social features (friend streaks, accountability groups) are v2.
- **Progress is always visible.** Streak count and XP level show on the home tab bar.
- **One primary action per screen.** The "Mark as Read" button and the "Next" button are never competing with another CTA.
- **Empty states are designed.** First-time user sees a warm welcome, not a blank list.

---

## 7. Navigation Structure (GoRouter)

```
/                           ← Splash / auth check
/onboarding                 ← First launch only
/home                       ← Tab scaffold
  /home/big-story           ← Tab 1: Big Story home
    /big-story/:id          ← Story reader
    /big-story/:id/quiz     ← Story quiz
    /big-story/:id/complete ← Completion screen
  /home/discipline          ← Tab 2: The Discipline home
    /chapter/:book/:chapter ← Chapter reader (:book is a slug, e.g. mark, 1-samuel)
  /home/profile             ← Tab 3: Profile + stats + milestones
/settings                   ← Pushed from profile
/sign-in                    ← Shown if guest tries to sync
```

Bottom tab bar: 3 tabs — **The Big Story** | **The Discipline** | **Profile**. Tab bar always shows current streak count as a badge on The Discipline tab.

---

## 8. Flutter Packages (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # Firebase
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  cloud_firestore: ^5.4.3
  firebase_messaging: ^15.1.3
  firebase_analytics: ^11.3.3
  firebase_remote_config: ^5.1.3

  # Auth
  sign_in_with_apple: ^6.1.2
  google_sign_in: ^6.2.1

  # State & Navigation
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5
  go_router: ^14.3.0

  # Local storage
  hive_flutter: ^1.1.0

  # Notifications
  flutter_local_notifications: ^17.2.3

  # Animations
  lottie: ^3.1.2

  # Fonts
  google_fonts: ^6.2.1

  # Utilities
  intl: ^0.19.0              # Date formatting
  uuid: ^4.4.2               # ID generation
  path_provider: ^2.1.4      # File system paths

  # Future: monetization (wired but inactive in MVP)
  purchases_flutter: ^7.4.0  # RevenueCat

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.11
  riverpod_generator: ^2.4.3
  flutter_launcher_icons: ^0.13.1
  flutter_native_splash: ^2.4.1
  hive_generator: ^2.0.1
```

---

## 9. Firebase Configuration Checklist

Perform these steps in Xcode and Firebase Console before writing any app code:

- [ ] Create Firebase project at console.firebase.google.com
- [ ] Add iOS app (bundle ID: `com.[yourname].biblereader` — choose now, cannot change after App Store submission)
- [ ] Add Android app (package name: same convention, e.g., `com.yourname.biblereader`)
- [ ] Download `GoogleService-Info.plist` → drag into Xcode project root (not a subfolder)
- [ ] Download `google-services.json` → place in `android/app/`
- [ ] Run `flutterfire configure` CLI to generate `firebase_options.dart`
- [ ] Enable Authentication providers: Apple, Google, Anonymous
- [ ] Create Firestore database (start in test mode, lock down rules before submission)
- [ ] Generate APNs Auth Key in Apple Developer portal → upload to Firebase (Project Settings → Cloud Messaging → iOS)
- [ ] Enable Push Notifications capability in Xcode (Signing & Capabilities tab)
- [ ] Enable Background Modes → Remote notifications in Xcode

---

## 10. Firestore Security Rules (before App Store submission)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null
                         && request.auth.uid == userId;
    }
    // Content documents (read-only for all authenticated users)
    match /content/{document=**} {
      allow read: if request.auth != null;
      allow write: if false;
    }
  }
}
```

---

## 11. .cursorrules File

Create this file at the project root. Cursor reads it automatically as persistent context.

```
# Bible Reading App — Cursor Rules

## Project
Flutter (Dart) gamified Bible reading app. Two tracks: "The Big Story" (50 curated stories)
and "The Discipline" (daily chapter reading). Target user: unchurched Gen Z.

## Architecture
- Feature-first folder structure: lib/features/{feature}/screens|providers|models
- State management: Riverpod (flutter_riverpod ^2.5.1) with riverpod_annotation
- Navigation: GoRouter
- Local storage: Hive (offline-first, sync to Firestore async)
- Never use setState except for ephemeral UI animation state
- Always use AsyncNotifierProvider for Firebase operations
- Never access Firebase directly from widgets — always via service classes in lib/core/services/

## Code Style
- Dart: follow flutter/dart official style guide
- All files snake_case, all classes PascalCase
- Prefer const constructors everywhere possible
- All colors from AppColors class — never hardcode hex values in widgets
- All strings that display to users in a constants file (l10n-ready)
- Every public method and class gets a brief doc comment

## Firebase
- Firebase project: [your-project-id]
- iOS bundle ID: com.[yourname].biblereader
- Android package: com.[yourname].biblereader
- Firestore path pattern: users/{uid}/stats, users/{uid}/settings, etc.

## Content
- WEB Bible text bundled as local JSON assets — never fetch from network in MVP
- 50 Big Story units in assets/content/big_story/story_NNN_*.json
- Do not generate or modify Bible passage text — it is pre-loaded

## Do Not
- Do not add leaderboards, hearts/lives, or social features (v2)
- Do not use RevenueCat IAP in MVP (wired, not active)
- Do not make Firestore reads block the UI — always show Hive data first
- Do not send notifications on the user's Sabbath day (check settings.sabbath_day)
- Do not escalate notification urgency — one calm reminder per day maximum
```

---

## 12. MVP Scope vs. V2

### MVP (Ship This)
- The Big Story: all 50 stories, sequential unlock, 2-question quiz, XP, completion animation
- The Discipline: canonical reading plan, streak, Sabbath Mode, Grace Reset
- Streak + XP + 5 level tiers
- Streak milestone celebrations (7, 30, 100, 365 days)
- Local notifications (daily reminder, milestone)
- Firebase Auth (Apple, Google, Guest)
- Firestore sync (progress saved to cloud)
- Firebase Analytics (all events from Section 5.8)
- Dark mode
- Onboarding flow (3 screens)

### V2 (Plan, Don't Build)
- The Discipline: chronological reading plan option
- Social: friend streaks, accountability groups (Wesleyan "Christian conferencing")
- Home screen widget (today's verse / streak count)
- App badge (streak count)
- Bible Project-style genre literacy cards per story
- Audio reading (text-to-speech or recorded)
- Server-sent push notifications (milestone encouragement, new content)
- Freemium supporter IAP (RevenueCat already wired)
- Android large screen / tablet layout

---

## 13. Development Workflow

### The Cursor + Xcode Loop

1. **Xcode:** Initialize Flutter project, configure capabilities (Push Notifications, Sign in with Apple), set Bundle ID
2. **Cursor:** All Dart/Flutter code — features, providers, widgets, services
3. **Xcode:** Build and run on simulator or device; copy compiler errors back to Cursor
4. **Cursor:** Fix errors, iterate
5. **Xcode:** TestFlight upload when ready for beta

**Never let Cursor touch:**
- `Info.plist` (Xcode manages this)
- `*.xcodeproj` files
- `Podfile.lock`
- `GoogleService-Info.plist`
- `google-services.json`

**Good Cursor prompt pattern:**
> "Using Riverpod with AsyncNotifierProvider, create the StreakProvider in lib/features/gamification/providers/streak_provider.dart. It should: read the current streak from Hive on init, write to Hive immediately on update, sync to Firestore async after writing to Hive, apply Sabbath Mode logic (if today matches settings.sabbath_day, do not advance the streak but do not break it either), and apply Grace Reset logic (if exactly one day was missed, preserve streak and increment grace_resets_used). See the data model in Section 4 of technical_spec.md."

The more specific your Cursor prompts, the less editing you do. Reference section numbers from this spec directly in prompts.

---

## 14. Pre-Submission Checklist

- [ ] Apple Developer Program enrolled ($99/year)
- [ ] Google Play Console registered ($25 one-time)
- [ ] Privacy policy URL live (Termly or iubenda — free tier sufficient)
- [ ] App Store Connect: app record created, metadata entered, screenshots prepared
- [ ] TestFlight: distributed to beta testers (minimum: developer + one real user)
- [ ] All 50 Big Story stories content-reviewed (GenAI pipeline + human pass)
- [ ] Firestore security rules locked (not test mode)
- [ ] Firebase Analytics: verify events arriving in dashboard
- [ ] Notification permission prompt tested on real device
- [ ] Sign in with Apple tested on real device (does not work in simulator)
- [ ] Sabbath Mode tested: no notification on Sabbath day, streak preserved
- [ ] Grace Reset tested: missed one day, invoked reset, streak preserved
- [ ] Dark mode tested on both iOS and Android
- [ ] Offline mode tested: airplane mode, read a chapter, verify Hive saves, verify Firestore syncs when back online
- [ ] App icon and splash screen verified on iPhone SE (smallest supported) and iPad

