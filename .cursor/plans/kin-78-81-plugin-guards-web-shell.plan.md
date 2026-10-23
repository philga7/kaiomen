# KIN-78 + KIN-81 — Plugin web guards + brand web shell (SDD plan)

**Spec:** [KIN-78](https://informedcrew.atlassian.net/browse/KIN-78), [KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) (parent epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)). Context-only: KIN-48/49/50.

**Approach (confirmed with Phil, 2026-10-23):**
- **KIN-78 → SDD** — multi-plugin inventory + runtime audit; may need guards only where failures show; DECISIONS inventory.
- **KIN-81 → SDD** — coordinated `web/index.html` / manifest / icons / loading screen.

**Branch:** `cursor/kin-78-81-web-guards-shell-e305`. Multi-ticket PR: exactly one Conventional Commit per ticket.

## Phil grill rulings (binding)

1. **Icons:** Interim brand mark generated from AppColors; source checked into repo; note on KIN-48.
2. **Native:** Web-only; leave `flutter_launcher_icons` / `flutter_native_splash` native generation for KIN-49/50.
3. **`purchases_flutter`:** Remove from pubspec; record in DECISIONS.
4. **Proof:** Chrome-platform test that boots past Hive/Firebase without throw + manual `flutter run -d chrome` walkthrough. No KIN-87 harness.
5. **Hive:** Verify IndexedDB R/W survives reload in Chrome; findings → KIN-85 comment only.
6. **KIN-95:** Does not ride along.

## Global Constraints

- Flutter 3.44.5 (CI pin). `flutter analyze --fatal-infos`, `flutter test`, `flutter build web --release`, `test/repo/` before PR.
- Guard only where a real web failure shows; keep mobile paths intact for native-later.
- No secrets. Hive-first. Firebase only via services (bootstrap exception in `main.dart` / `firebase_options.dart`).
- Theme colours from `AppColors`: parchment `#F7F6F2`, amber `#C17D3C`, text `#1A1714`.
- Docs: ROADMAP Current next → KIN-13/14 after marking KIN-78/81 Done-on-merge; trim crowded Done rows from top table (keep in KIN-75 table). DECISIONS: plugin inventory + purchases removal + web icon choice. VISION only if direction changes (expected: no).
- Final history: `fix(KIN-78): …` then `feat(KIN-81): …` (controller squashes task commits per ticket).
- Do not implement deferred work (KIN-79/80/83–87/91–95, etc.); propose only.

## State before Task 1

- `lib/` does not import `purchases_flutter`, `flutter_local_notifications`, `sign_in_with_apple`, or `google_sign_in` yet.
- KIN-82: web release compiles; KIN-77: Firebase boots in Chrome.
- Web shell is Flutter defaults (`#0175C2`, “A new Flutter project.”).

---

## Task 1 (KIN-78): Runtime audit + remove purchases + inventory

1. Run `flutter run -d chrome` (or web-server + Chrome) and note any throw on startup or first navigation of existing screens. Guard **only** on proven failures (conditional import / `kIsWeb` no-op). Prefer no new public interfaces.
2. Remove `purchases_flutter` from `pubspec.yaml` and run `flutter pub get`.
3. Add DECISIONS entry (newest first): plugin inventory table (web-supported / needs guard / deferred / removed) covering at minimum: `flutter_local_notifications`, `sign_in_with_apple`, `google_sign_in`, `purchases_flutter`, `flutter_native_splash`, `flutter_launcher_icons`, Hive/`path_provider`, Firebase plugins. Record RevenueCat removal. Note deferred native behaviour.
4. Add a Chrome-platform regression test proving boot past Firebase + Hive init without throw (and Hive read/write survives a simulated persistence check appropriate for the platform). Prefer `flutter test --platform chrome` on a focused file; if Firebase in tests is awkward on Chrome, isolate the Hive/web path and document the manual Chrome boot for Firebase in the PR test plan.
5. Repo test: `pubspec.yaml` does not contain `purchases_flutter`; DECISIONS contains the inventory entry / RevenueCat removal note.
6. Analyze + affected tests green.

Commit (later squash into ticket commit): work under KIN-78 only.

## Task 2 (KIN-81): Brand web shell + interim icons

1. Generate interim Kindling mark (amber flame/kindling motif on parchment, using AppColors). Source: `assets/brand/kindling-mark-interim.svg` (and/or PNG 1024). Derive favicon, Icon-192, Icon-512, maskable 192/512, apple-touch-icon. Replace Flutter defaults under `web/`.
2. Update `web/index.html`: title Kindling; description from product copy; `theme-color` amber `#C17D3C`; iOS meta (`apple-mobile-web-app-*`, apple-touch-icon); loading screen (HTML/CSS) before Flutter first frame that matches parchment/amber; hide/remove on Flutter ready (standard Flutter web loader pattern).
3. Update `web/manifest.json`: name/short_name Kindling; description; `display` standalone; `start_url` `.`; background parchment `#F7F6F2`; theme amber `#C17D3C`; icons including maskable.
4. Repo tests asserting manifest/index contain Kindling, theme-color, and not Flutter default blue / “A new Flutter project.”
5. ROADMAP: mark KIN-78/81 shipped (Done on merge); Current next → KIN-13/14; trim Done clutter from top Current next table (keep KIN-75 table rows). DECISIONS: web shell / interim icon choice (KIN-48 still owns final 1024). Do not change VISION unless needed.
6. Analyze + tests + `flutter build web --release`.

Commit under KIN-81 only.

## Task 3 (controller): Squash, verify, PR

1. Squash to exactly two commits: `fix(KIN-78): …` and `feat(KIN-81): …`.
2. Full suite: analyze, test, build web --release, test/repo.
3. Manual Chrome walkthrough + phone-width (~390) loading screen / manifest check; Hive reload check → comment draft for KIN-85.
4. Push, open PR (title names KIN-78, KIN-81), CI green link, Claude review resolve.
5. Comment PR+CI on KIN-78 and KIN-81; note interim icons on KIN-48; propose Done (do not transition); follow-up Jira gate ask.
