# KIN-77 — Firebase web options + Chrome boot (SDD plan)

**Spec:** [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77) (parent epic KIN-75). Console prerequisites [KIN-56](https://informedcrew.atlassian.net/browse/KIN-56) / [KIN-57](https://informedcrew.atlassian.net/browse/KIN-57) are Done. Approach: SDD (explicit in Phil's prompt; overrides the TDD line in the ticket body).

**Branch:** `feat/kin-77-firebase-web-options`. Multi-ticket PR (KIN-56, KIN-57, KIN-77) but only KIN-77 changes the repo; KIN-56/57 are Jira-only and their ROADMAP rows ride in the KIN-77 commit.

## State before Task 1 (controller, already done, uncommitted on the branch)

- The controller ran `flutterfire configure --yes --project=kindling-prod-7eded --platforms=android,ios,web --android-package-name=com.sandiebeach.kindling --ios-bundle-id=com.sandiebeach.kindling --web-app-id=1:8133713019:web:f0c6302cec2e375b3616de --out=lib/firebase_options.dart`. It reused the three existing apps (no new registrations).
- Uncommitted changes: `lib/firebase_options.dart` (adds `static const FirebaseOptions web`; `currentPlatform` returns `web` when `kIsWeb`) and `firebase.json` (adds `"web": "1:8133713019:web:f0c6302cec2e375b3616de"` under `flutter.platforms.dart["lib/firebase_options.dart"].configurations`). Treat these as generated: do not hand-edit them.
- Boot spike: `flutter run -d web-server` + browser loaded the home screen; `firebase_core.getApps()` returned `[DEFAULT]` with the web appId. All Firebase plugin web modules (core, auth, firestore, messaging, analytics, remote_config) loaded. **No `kIsWeb` guards are needed**; `lib/main.dart` does not change.

## Global Constraints

- Web Firebase values are public identifiers and are committed, same as iOS/Android (Phil, 2026-10-22). Never commit service-account JSON, private keys or `.env`.
- Web app id: `1:8133713019:web:f0c6302cec2e375b3616de`. Project id: `kindling-prod-7eded`. Auth domain: `kindling-prod-7eded.firebaseapp.com`.
- `firebase.json` has **no** `hosting` key (DECISIONS 2026-10-22: Vercel hosts, Firebase Hosting is out).
- Firebase calls stay in `lib/core/services/`; `lib/main.dart` + `lib/firebase_options.dart` are the bootstrap exception.
- Tests are Dart (`flutter_test`), repo-file tests read paths relative to the project root with `dart:io` like `test/repo/hosting_docs_test.dart`. Everything passes `flutter analyze --fatal-infos`.
- `test/repo/hosting_docs_test.dart` must keep passing: VISION/ROADMAP/technical_spec contain `Vercel` and never the string `Firebase Hosting`; the Vercel decision stays the newest DECISIONS entry.
- Final history is one commit `feat(KIN-77): Firebase web options so the app boots in Chrome` (controller squashes).

## Task 1: Commit the generated config with regression tests

TDD against the generated files.

1. Create `test/core/firebase_options_test.dart` (group `DefaultFirebaseOptions.web`):
   - `DefaultFirebaseOptions.web.appId` equals the web app id; `.projectId` equals the project id; `.authDomain` equals the auth domain.
   - `web`, `android` and `ios` share the same `projectId` and `messagingSenderId`.
2. Create `test/repo/firebase_config_test.dart` (group `firebase.json`):
   - Parse with `jsonDecode`; `flutter.platforms.dart["lib/firebase_options.dart"].configurations.web` equals the web app id, and `android` / `ios` keys are still present.
   - Top-level map has no `hosting` key.
   - `lib/firebase_options.dart` source does not contain `have not been configured for web` (guards against a regeneration that drops web).
3. Prove red: temporarily restore the `main` versions (`git stash` the two generated files, or `git show main:<path>`), run both test files and confirm they fail; restore the generated files and confirm green. Record both runs in the report.
4. Run `flutter analyze --fatal-infos` and the two test files.

Commit (controller squashes later): `test(KIN-77): web firebase options + firebase.json guards` including the two generated files.

## Task 2: Docs reflect that web boots

1. `README.md`:
   - Status paragraph: replace the sentence saying the web app does not boot yet with one saying Firebase is configured for web and `flutter run -d chrome` boots the app (KIN-77). Keep the ROADMAP/Jira sentence.
   - Delete the line under the command block that says `flutter run -d chrome` stops at Firebase initialization.
2. `docs/technical_spec.md` §9 "Firebase Configuration Checklist": make it web-first without rewriting the native items. Tick (`[x]`) items done today: create Firebase project; add iOS app; add Android app; download plist; download google-services.json; enable Auth providers. Add, right after the Android line, `- [x] Add web app \`kindling-web\` (Vercel hosts the web build; no Firebase Hosting)`. Change the flutterfire line to `- [x] Run \`flutterfire configure\` with \`--platforms android,ios,web\` to generate \`firebase_options.dart\` (KIN-77)`. Leave Firestore DB, APNs, Xcode capability lines unticked. Change the intro sentence to `Firebase console steps (web first; native items stay for native-later):`. Do not write the string `Firebase Hosting`.
3. `docs/DECISIONS.md`, entry "2026-10-22 — CI compiles the web release on every PR", Consequences first bullet: replace `Firebase web options are still missing ([KIN-77](...))` with `Firebase web options landed in [KIN-77](https://informedcrew.atlassian.net/browse/KIN-77); boot is checked by hand until browser smoke tests ([KIN-87](https://informedcrew.atlassian.net/browse/KIN-87))`. Add no new DECISIONS entry.
4. `docs/ROADMAP.md`:
   - "Current next" table: replace the `**1**` KIN-56/57 row with two `Done` rows (`[KIN-56]… | Firebase console: web app \`kindling-web\` registered`, `[KIN-57]… | Auth providers Google/Apple/Anonymous; Vercel domains still to add (KIN-83)`), placed after the KIN-88 Done row. Replace the `**2**` KIN-77 row with `| Shipped (PR open) | [KIN-77](…) | Web \`firebase_options\` + Chrome boot — Done on merge |`. Renumber: KIN-78/81 becomes `**1**`, KIN-13/14 becomes `**2**`.
   - `**Next:**` line: `KIN-78/81 (plugin web guards, web shell branding) → KIN-13/14 (StreakProvider + XPProvider).`
   - KIN-75 table row 2 (KIN-77): summary `Firebase web app + web \`firebase_options\` — **shipped, PR open**`, approach `SDD`.
   - Sequence table KIN-11 notes: `Console + auth providers Done (KIN-56/57); rules (KIN-58) next`.
5. Extend `test/repo/firebase_config_test.dart` with group `docs`: README does not contain `does not boot yet`; ROADMAP contains a row starting `| Done | [KIN-56]` and one starting `| Done | [KIN-57]`; DECISIONS does not contain `Firebase web options are still missing`.
6. Run `flutter test test/repo` and `flutter analyze --fatal-infos`.

Commit: `docs(KIN-77): web boots; roadmap marks KIN-56/57 done`.
