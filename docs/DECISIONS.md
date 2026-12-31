# Kaiomen decisions

Short record of product/engineering choices that agents and humans should not rediscover from chat. Newest first. When a decision changes, update this file in the same change set as Jira/ROADMAP.

---

## 2026-12-30 — Dark mode controls, keyboard focus and picker colors

**Status:** Accepted (Phil, 2026-12-30). Updates items 4 and 5 of 2026-10-30 for dark mode.
**Jira:** [KIN-47](https://informedcrew.atlassian.net/browse/KIN-47) (epic [KIN-8](https://informedcrew.atlassian.net/browse/KIN-8))

### Context

The v0.41.2 dark mode QA pass measured control outlines and progress tracks near 1.2:1, Material's default browns and olive in the time picker, and a focus fill that made text hard to read.

### Decision

1. **New token `AppColors.controlDark` (`#76726B`).** Dark outlines of controls, unfilled controls and progress tracks use it, through `KindlingColors.control`. It is at least 3:1 on every dark background.
2. **`ruleDark` (`#2E2B27`) stays for divider lines and panel borders only.** It is decorative and has no contrast target. Do not use it to show a control's edge.
3. **Progress bars have a 2px gap in dark** between the amber and the track, because those two colors are only 1.4:1 apart.
4. **Keyboard focus in dark is a 2px `amberLight` outline over a faint amber fill.** Amber buttons get a `parchment` outline outside their edge. It shows for keyboard and mouse input, not touch. Use `FocusRing` for a custom control; buttons get theirs from the theme.
5. **The time picker is Flutter's own, recolored.** So are the tooltip and the rest of the dark color scheme, which now names every role instead of deriving it from a seed.
6. **The System appearance tile is split light and dark, in both themes.** It is the only light mode change.

### Consequences

- Contrast targets are pinned by `test/core/theme/dark_tokens_test.dart`: 4.5:1 for small text, 3:1 for controls, tracks and focus.
- [KIN-174](https://informedcrew.atlassian.net/browse/KIN-174) replaces the Profile calendar and must keep these colors.
- Quiz answers and onboarding choices take no keyboard focus at all, in either theme: [KIN-211](https://informedcrew.atlassian.net/browse/KIN-211).

---

## 2026-12-27 — Kaiomen is proprietary to Sandiebeach LLC

**Status:** Accepted (Phil, 2026-12-27)
**Jira:** [KIN-203](https://informedcrew.atlassian.net/browse/KIN-203) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)), PR #130

### Context

The repo had no license of its own. Phil's other Sandiebeach LLC repos, informed-news and informed-flow, already carry a proprietary one.

### Decision

1. **License.** [LICENSE](../LICENSE) is the Sandiebeach LLC proprietary license, all rights reserved, copyright 2026. `package.json` says `UNLICENSED` and stays private.
2. **What is claimed.** [COPYRIGHT.md](../COPYRIGHT.md) lists the app, the original content written for it, the name and artwork, and the project docs.
3. **What is not claimed.** The World English Bible text is in the public domain. Open-source packages and the tooling in [THIRD_PARTY.md](../THIRD_PARTY.md) keep their own licenses.

### Consequences

- If the repo is ever made public, reading the source is allowed and using it is not.
- `test/repo/license_test.dart` pins the wording.

---

## 2026-12-27 — The "main requires CI" rule is off until releases have a deploy key

**Status:** Accepted (Phil, 2026-12-27). Updates item 6 of 2026-11-13 and item 7 of 2026-11-01.
**Jira:** [KIN-73](https://informedcrew.atlassian.net/browse/KIN-73) (still **Backlog**)

### Context

Those entries say the GitHub plan has no rulesets. That is out of date: on 2026-12-27 GitHub was enforcing a ruleset on `main`, "main requires CI" (squash only, the Flutter check required, no bypass). It also refused the version commit that Semantic Release pushes to `main`, which blocked the release and the production deploy.

### Decision

1. **The rule is Disabled.** Phil turned it off on 2026-12-27 so releases could go through, after removing a misnamed "PR Title" check from it.
2. **It goes back on only after the release deploy key exists.** The steps are in [CONTRIBUTING.md](../CONTRIBUTING.md), "Required CI on `main`": create the key, then let deploy keys bypass the rule.
3. **Until then the merge gate is process,** as before: Phil says "ship it" and the required check is green.

### Consequences

- Turning the rule on without the key stops every release and production deploy.

---

## 2026-12-26 — Google accounts save progress; guests stay on the device

**Status:** Accepted (Phil, 2026-12-26). Partly built, and nothing is on for readers yet.
**Jira:** [KIN-18](https://informedcrew.atlassian.net/browse/KIN-18) (sync: [KIN-188](https://informedcrew.atlassian.net/browse/KIN-188) to [KIN-192](https://informedcrew.atlassian.net/browse/KIN-192)), [KIN-27](https://informedcrew.atlassian.net/browse/KIN-27) (linking: [KIN-193](https://informedcrew.atlassian.net/browse/KIN-193) to [KIN-196](https://informedcrew.atlassian.net/browse/KIN-196))

### Context

Progress lives in one browser, so clearing that browser loses it. A guest account lives in the same storage, so it can't bring progress back.

### Decision

1. **Only Google accounts sync.** A guest's progress never leaves the browser.
2. **Nothing already earned is lost when two devices meet.** Finished chapters and stories from both count, and the best quiz score, XP and longest streak win. If both devices changed the streak, the later last-read day wins; the two runs join up when the later one covers every day in between, not counting rest days.
3. **Link, don't replace.** Adding Google to a guest keeps the same account.
4. **Signing out clears this browser's progress,** after it is safely in the account. If something hasn't been saved, the app says so first.
5. **Readers can delete their account themselves,** from the day sign-in is on.
6. **The new privacy wording ships in the same release that turns the Google button on.** Phil approved that wording on 2026-12-26. Its "What we count" paragraph is now the 2026-12-27 version (see the analytics entry).
7. **Stay on Firebase's free Spark plan.** If a sync is refused, the app carries on with local progress.

### Consequences

- **Shipped in v0.31.0:** the merge rules ([KIN-188](https://informedcrew.atlassian.net/browse/KIN-188), nothing calls them yet), the Firestore rules ([KIN-189](https://informedcrew.atlassian.net/browse/KIN-189)) and linking ([KIN-193](https://informedcrew.atlassian.net/browse/KIN-193)). Phil published the Firestore rules on 2026-12-27, so a Google reader can reach only their own data and everyone else is refused. They replace the deny-all rules from [KIN-58](https://informedcrew.atlassian.net/browse/KIN-58).
- **Not built:** loading and saving, syncing while in use, reading history, the account section and account deletion ([KIN-190](https://informedcrew.atlassian.net/browse/KIN-190), [KIN-191](https://informedcrew.atlassian.net/browse/KIN-191), [KIN-192](https://informedcrew.atlassian.net/browse/KIN-192), [KIN-194](https://informedcrew.atlassian.net/browse/KIN-194), [KIN-195](https://informedcrew.atlassian.net/browse/KIN-195)).
- **The button is still hidden** (`AppFlags.signInEnabled` is false). [KIN-196](https://informedcrew.atlassian.net/browse/KIN-196) turns it on, after the parts above and Phil's remaining Google and Firebase console steps.

---

## 2026-12-26 — The Big Story launches with 10 reviewed stories

**Status:** Accepted (Phil, 2026-12-26). Partly built.
**Jira:** [KIN-20](https://informedcrew.atlassian.net/browse/KIN-20) (app: [KIN-197](https://informedcrew.atlassian.net/browse/KIN-197) to [KIN-200](https://informedcrew.atlassian.net/browse/KIN-200)), [KIN-21](https://informedcrew.atlassian.net/browse/KIN-21) and [KIN-22](https://informedcrew.atlassian.net/browse/KIN-22) (words: [KIN-201](https://informedcrew.atlassian.net/browse/KIN-201)), [KIN-187](https://informedcrew.atlassian.net/browse/KIN-187)

### Context

The app had one story written into the code, and its verses weren't our WEB text. Fifty stories is a long pole, and the Content Spec that the tickets name does not exist.

### Decision

1. **Launch with 10 stories,** then add more in batches. Readers see "Story 3 of 10", counting what they can open, not "of 50".
2. **Stories are files.** Each live story is one JSON file in `assets/content/big_story/` plus a line in `index.json`.
3. **Bible text is by reference.** A story file names its passages and the app reads our bundled WEB text. Only short checked quotes sit in the file.
4. **Drafts stay out of the app.** They go in `content_drafts/big_story/` (created with the first drafts, [KIN-201](https://informedcrew.atlassian.net/browse/KIN-201)), which is not bundled, because anything in the live folder is public.
5. **Our own words, checked against public-domain commentators** (Wesley, Clarke, and Whedon for the New Testament) in the Christian Open Library. The framing is that God's invitation is open to everyone.
6. **Phil reviews every story before it goes live,** about five at a time.
7. **Story numbers are fixed once readers have progress,** because progress is saved by number.

### Consequences

- **Shipped in v0.31.0:** The Arrival shows our WEB text ([KIN-187](https://informedcrew.atlassian.net/browse/KIN-187)), and the story files, loader and checks are in ([KIN-197](https://informedcrew.atlassian.net/browse/KIN-197)) with story 1's approved words. The reader still shows the built-in sample until [KIN-198](https://informedcrew.atlassian.net/browse/KIN-198).
- Story 2's words are approved and wait for [KIN-201](https://informedcrew.atlassian.net/browse/KIN-201), which also drafts stories 3 to 5.
- This narrows the vertical slice in [ROADMAP.md](ROADMAP.md) to a number. The 50-story goal in [VISION.md](VISION.md) stands.

---

## 2026-12-23 — When a Big Story counts

**Status:** Accepted (Phil, 2026-12-21 for the ledger, 2026-12-23 for completion)
**Jira:** [KIN-180](https://informedcrew.atlassian.net/browse/KIN-180), [KIN-127](https://informedcrew.atlassian.net/browse/KIN-127), [KIN-15](https://informedcrew.atlassian.net/browse/KIN-15)

### Decision

1. **A story counts as finished after its quiz,** with any score. Reading it without the quiz leaves Home on Start.
2. **The ledger lists a finished story at most once per story per day.** Reading it again on another day adds a row. Quiz rows and XP totals are unchanged.

### Consequences

- Home's button says Continue once a story is finished, and Start until then. This updates the label rule from 2026-11-04.
- Before a second story can be opened, readers who finished the quiz before [KIN-127](https://informedcrew.atlassian.net/browse/KIN-127) need their progress filled in from the saved quiz result. That is [KIN-204](https://informedcrew.atlassian.net/browse/KIN-204), which ships before [KIN-199](https://informedcrew.atlassian.net/browse/KIN-199) opens story 2.

---

## 2026-12-22 — Analytics is back, behind a privacy notice

**Status:** Accepted (Phil, 2026-12-22; privacy wording updated 2026-12-27)
**Jira:** [KIN-183](https://informedcrew.atlassian.net/browse/KIN-183), [KIN-93](https://informedcrew.atlassian.net/browse/KIN-93), [KIN-36](https://informedcrew.atlassian.net/browse/KIN-36) to [KIN-39](https://informedcrew.atlassian.net/browse/KIN-39) (epic [KIN-6](https://informedcrew.atlassian.net/browse/KIN-6))

### Context

[KIN-143](https://informedcrew.atlassian.net/browse/KIN-143) removed `firebase_analytics` because nothing used it. Launch needs to show whether people finish chapters and stories.

### Decision

1. **`firebase_analytics` returns,** used only in `lib/core/services/analytics_service.dart`.
2. **Notice first.** A line on Welcome links to a `/privacy` page, and Settings has a "Share how you use Kaiomen" switch, on by default.
3. **Four conditions, checked on every call.** The site is `kaiomen.informedcrew.com`, onboarding is complete, the notice was seen, and the switch is on. Previews, CI and localhost never count.
4. **Never sent:** the user id, a name, an email, or which rest day was picked.
5. **Page tracking is turned off in Google Analytics,** not in our code (Phil, 2026-12-25).
6. **The privacy page names what is counted** (Phil, 2026-12-27): daily time, whether a rest day is chosen, chapters and stories finished, quiz scores and streak lengths.

### Consequences

- Counting started with v0.30.0. The event names are in the tech spec, 5.8.
- A reader who skips Welcome by opening a later step is not counted. Claude chose that while building [KIN-93](https://informedcrew.atlassian.net/browse/KIN-93) and flagged it in PR #119. Phil can change it.
- [KIN-40](https://informedcrew.atlassian.net/browse/KIN-40) stays open for the `sign_in` event, which can't be checked until [KIN-196](https://informedcrew.atlassian.net/browse/KIN-196).
- **Open:** whether readers in the EU and UK must opt in. Decide before Kaiomen opens to the public.

---

## 2026-12-22 — Launch choices for sign-in, streaks and saved data

**Status:** Accepted (Phil, 2026-12-22: "All as recommended")
**Jira:** [KIN-26](https://informedcrew.atlassian.net/browse/KIN-26), [KIN-181](https://informedcrew.atlassian.net/browse/KIN-181), [KIN-25](https://informedcrew.atlassian.net/browse/KIN-25), [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24), [KIN-98](https://informedcrew.atlassian.net/browse/KIN-98), [KIN-159](https://informedcrew.atlassian.net/browse/KIN-159), [KIN-28](https://informedcrew.atlassian.net/browse/KIN-28), [KIN-67](https://informedcrew.atlassian.net/browse/KIN-67)

### Decision

1. **Guest sign-in is silent,** right after onboarding. If it fails, the reader carries on and the app tries again at the next launch.
2. **The app opens without waiting for Firebase** ([KIN-181](https://informedcrew.atlassian.net/browse/KIN-181)).
3. **Google sign-in uses a popup,** through `firebase_auth`. The button stays hidden until linking works (see 2026-12-26).
4. **Apple sign-in moves to the native app.** It is off the web launch list.
5. **Grace Reset is offered just before a late read is recorded,** when exactly one day was missed: "Keep my streak" or "Start fresh". [KIN-29](https://informedcrew.atlassian.net/browse/KIN-29) is closed because this covers it.
6. **Milestones get a quiet card on Home** at 7, 30, 100 and 365 days, with no full-screen animation. [KIN-30](https://informedcrew.atlassian.net/browse/KIN-30) is folded in.
7. **The rest day gets a message on Home,** dismissed for that day. There is no gold calendar.
8. **A saved value of the wrong type falls back to its default** instead of blocking startup. A box that won't open at all is [KIN-186](https://informedcrew.atlassian.net/browse/KIN-186), which still needs a plan.

### Consequences

- All of these are live except the hidden Google button and [KIN-186](https://informedcrew.atlassian.net/browse/KIN-186).
- A guest's id can change after a Google server error, so nothing may depend on it being permanent.
- The rule about no notifications on the rest day is now [KIN-185](https://informedcrew.atlassian.net/browse/KIN-185). It is deferred, since the app sends no notifications yet.

---

## 2026-12-22 — Keep CanvasKit, and warn when the web app grows

**Status:** Accepted (Phil, 2026-12-22)
**Jira:** [KIN-91](https://informedcrew.atlassian.net/browse/KIN-91) (script), [KIN-182](https://informedcrew.atlassian.net/browse/KIN-182) (CI step); offline loading is [KIN-184](https://informedcrew.atlassian.net/browse/KIN-184)

### Decision

1. **Keep CanvasKit,** Flutter's default web renderer.
2. **CI warns when `main.dart.js` is more than 10% over a committed baseline** (`tool/web_bundle_baseline`, 3,111,408 bytes, from v0.22.0). Growth never fails the build.
3. **The baseline is fixed,** not "the last build", so slow growth still trips it. A pull request that adds weight on purpose raises it in the same change.
4. **Offline loading is separate work** and needs its own plan.

### Consequences

- The step fails only when the script, the baseline or the built file is missing or broken.

---

## 2026-12-19 — Wide-window tab bar stays, slim and under the content column

**Status:** Accepted (Phil, 2026-12-19)
**Jira:** [KIN-164](https://informedcrew.atlassian.net/browse/KIN-164) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)); updates item 1 of 2026-10-30 ([KIN-92](https://informedcrew.atlassian.net/browse/KIN-92))

### Context

The QA walk of v0.15.0 at 1248x671 saw the rail and an 80px full-width tab bar together, with the bar crowding CHAPTER PROGRESS on Discipline and Activity on Profile. The bar is there on purpose (2026-10-30, item 1). On Flutter web 3.44.5, a rail with the same tab semantics `NavigationBar` uses (tab bar container, merged tab nodes, selected state) still exposes no `role=tab` nodes, so removing the bar would leave screen readers and the Web smoke with no tabs.

### Decision

1. **Keep the bar on medium and expanded widths.** It stays the accessible nav: three tabs, keyboard reachable. Phil chose this over removing it or hiding it visually (offstage and zero-size nodes leave the web tree).
2. **Make it a page footer, not a second nav.** 56px instead of 80, sized to the 720px content column right of the rail, with a hairline and a 4px gap above it. Labels stay.
3. **Compact is unchanged.** Under 600px the full bottom bar stays and there is no rail.
4. **VISION.md** is unchanged.

### Consequences

- At 1248x671 the page loses 61px to the bar instead of 80, and the bar never overlaps it.
- If a later Flutter release puts the rail in the web accessibility tree, revisit removing the bar.

---

## 2026-12-19 — Claude builds most things while Cursor is paused

**Status:** Accepted (Phil, 2026-12-18 and 2026-12-19). **Corrected 2026-12-27 (Phil):** this entry first said Cursor was gone for good. It is paused. The Cursor steps in 2026-11-01 and both 2026-11-15 process entries are inactive until it returns.
**Jira:** none

### Context

The log splits work between Claude and Cursor (now Grok Build). Phil is not using Cursor for now, so catch-ups and rebases left to it did not happen.

### Decision

1. **Claude builds most things for now.** Claude can take tickets labelled for Cursor, including workflow edits when Phil asks for them.
2. **Cursor comes back** once a Grok upgrade can develop at Claude's level. Phil says when.
3. **An overnight build runs every night at 12:17 AM ET** (on since 2026-12-22). It opens pull requests for tickets Phil has put in scope, one at a time, and never merges. It does not edit workflows, the roadmap, this log, the vision or the skills, unless Phil makes an exception for one ticket.
4. **Docs catch-ups are Claude pull requests** for now, made when Phil asks. They still leave What's New alone.
5. **A stale branch gets `main` merged into it,** keeping every What's New entry. No force-push; the squash merge flattens it.

What does not change: Phil decides every merge, and the weekday work-hours rule.

### Consequences

- `AGENTS.md`, `CLAUDE.md` and the `kin-ship-loop` skill follow this since 2026-12-27. The skill, "Builder tag and split", keeps the rules that apply again when Cursor is back.

---

## 2026-12-19 — The Ledger look, in Kaiomen's colors

**Status:** Accepted (Phil, 2026-12-19)
**Jira:** epic [KIN-167](https://informedcrew.atlassian.net/browse/KIN-167), children [KIN-168](https://informedcrew.atlassian.net/browse/KIN-168) to [KIN-175](https://informedcrew.atlassian.net/browse/KIN-175)

### Decision

1. **Use the structure of Phil's Ledger design system** from informed-news, and keep Kaiomen's palette and both themes.
2. **Type.** Lora for scripture, titles and quiz questions. Geist replaces Inter for the interface. Geist Mono for dates, XP, verse numbers and chips.
3. **Color.** No new hues. Shades such as `rule`, `ruleStrong`, `amberInk` and `amberWash` derive from the palette.
4. **Shape.** 1px bordered panels, no shadows or gradients, one amber accent per screen. A signal color always comes with words.
5. **Scope is every proposed screen,** not a first wave.
6. **Mark as Read sits after the last verse,** not floating or docked ([KIN-178](https://informedcrew.atlassian.net/browse/KIN-178)).

### Consequences

- **Done:** tokens, widgets, reading history, both readers, quiz and Home ([KIN-168](https://informedcrew.atlassian.net/browse/KIN-168) to [KIN-173](https://informedcrew.atlassian.net/browse/KIN-173)).
- **To do:** Profile as "Your ledger" ([KIN-174](https://informedcrew.atlassian.net/browse/KIN-174)), then onboarding, Settings, Sign-in and Completion ([KIN-175](https://informedcrew.atlassian.net/browse/KIN-175)).

---

## 2026-12-18 — One CI run per change, and releases inside CI

**Status:** Accepted (Phil, 2026-12-18)
**Jira:** [KIN-161](https://informedcrew.atlassian.net/browse/KIN-161), [KIN-162](https://informedcrew.atlassian.net/browse/KIN-162)

### Context

Each pull request built the web app twice, and each merge ran the tests twice. GitHub Actions minutes are limited.

### Decision

1. **Build the web app once per CI run.** The preview deploys that same build.
2. **Docs-only pull requests skip the web build, preview and smoke.** Analyze and tests still run, because tests check the docs.
3. **`release.yml` is gone.** Semantic Release and Production deploy are jobs in `ci.yml`, after the analyze job.
4. **The PR title check no longer runs on a push,** since a push can't change the title.

### Consequences

- Older entries that name `release.yml` carry a note.

---

## 2026-12-17 — Cloudflare hosting setup: kaiomen-web, previews, and Access

**Status:** Accepted (Phil, 2026-12-17)
**Jira:** [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155), after [KIN-154](https://informedcrew.atlassian.net/browse/KIN-154); cutover [KIN-156](https://informedcrew.atlassian.net/browse/KIN-156); epic [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140)

### Context

The 2026-12-17 entry below moved hosting to Cloudflare. This entry records how it is set up. It follows informed-news (NEWS-423, NEWS-432) except where Kaiomen keeps per-PR previews.

### Decision

1. **One assets-only Worker, `kaiomen-web`.** No Worker script, no binding, no `run_worker_first`, so every request is a free static-asset request. `not_found_handling` is `single-page-application`. A repo test pins all of that. `wrangler.jsonc` is the config.
2. **Pinned Wrangler from GitHub Actions only.** `wrangler@4.173.1`, the version informed-news runs; `wrangler preview` needs 4.135 or later. Not `cf`: one pinned tool across both apps. Workers Builds stays disconnected.
3. **Previews.** A pull request gets the Preview `pr-<N>`, deleted when it closes. A push to `main` gets the Preview `main`, which replaces the Vercel stable alias.
4. **Production.** `deploy-web.yml` deploys a tag with `wrangler deploy`, called by `release.yml` under the same hold (`PRODUCTION_DEPLOY`), or run by hand with an older tag to roll back. **Since 2026-12-18 ([KIN-162](https://informedcrew.atlassian.net/browse/KIN-162)):** the caller is the Production deploy job in `ci.yml`; `release.yml` no longer exists. It then reads `version.json` through Access and requires the tag's sha. Until KIN-156 the production address is the Worker's `workers.dev` address.
5. **Cloudflare Access on the Worker, "All traffic".** Every address, previews included, is behind sign-in. The `kaiomen-ci-smoke` service token gets Web smoke and the production check through, sent as headers to the Worker's own origin only. This replaces Vercel Authentication and its bypass secret. `workers_dev` and `preview_urls` stayed off until Access was on, then went on together on 2026-12-18. A second policy, "Kaiomen Cloudflare account", lets members of the Cloudflare account sign in.
6. **First deploy through the connector.** Phil chose to let the Cloudflare connector create the Worker once, on 2026-12-17: a one-page placeholder with `workers_dev` and `preview_urls` off and no domain. That kept a production deploy out of pull-request jobs.
7. **Headers.** `Cache-Control: no-cache` on every file. Vercel's immutable rule for content-hashed files matched nothing, because Flutter's web output has none. informed-news's security headers on every file (Phil, 2026-12-18): `nosniff`, `X-Frame-Options: DENY`, `frame-ancestors 'none'`, `strict-origin-when-cross-origin`, and HSTS for a year without `includeSubDomains`. Also `X-Robots-Tag: noindex` until production is public.
8. **Token.** `CLOUDFLARE_API_TOKEN` (account plus the `informedcrew.com` zone) is shared with informed-news; no new token. **Corrected 2026-12-18 (Phil, KIN-156):** Kaiomen has its own token, `cloudflare-github-token-kaiomen` (Individual Workers Editor, no zone permissions), separate from informed-news's.

### Consequences

- In production a missing file such as `/assets/nope.json` gets the app shell with a 200, not a 404. Previews run a no-op Worker script that `wrangler preview` adds, so there the fallback answers only browser navigations and other misses get a 404. Web smoke fetches pages as navigations and accepts either answer for a missing file.
- GitHub environments are not used: they need a paid GitHub plan on a private repository.
- The Vercel secrets and project are retired in KIN-156, after the cutover is verified.

---

## 2026-12-17 — Host Kaiomen web on Cloudflare at kaiomen.informedcrew.com

**Status:** Accepted (Phil, 2026-12-16)
**Jira:** [KIN-154](https://informedcrew.atlassian.net/browse/KIN-154) (this decision), [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155) (hosting), [KIN-156](https://informedcrew.atlassian.net/browse/KIN-156) (cutover), epic [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140)

### Context

Vercel hosts the web app today (2026-10-22, 2026-10-28 and 2026-11-20 entries). Vercel's free Hobby plan does not allow commercial use, and Kaiomen may later be paid. informed-news, the other informedcrew.com app, moved its web app from Vercel to Cloudflare on 2026-12-15. This is the "PR B" that the 2026-12-12 rename entry left open, and row 10 of the [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140) cut.

### Decision

1. **Cloudflare hosts Kaiomen web.** The `informedcrew.com` zone is already on Cloudflare, and informed-news already runs this way there. GitHub Actions keeps building `flutter build web --release` on the pinned Flutter. Cloudflare serves the static output for production and for per-PR previews. The setup is [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155), which follows informed-news's assets-only Worker unless its plan says why not.
2. **New production host.** Production moves to `kaiomen.informedcrew.com`. `kindling.informedcrew.com` answers with a 301 redirect to the new host, keeping the path. The cutover is [KIN-156](https://informedcrew.atlassian.net/browse/KIN-156).
3. **Guest data resets.** The browser stores web guest data per address, so readers start fresh at the new host. That was accepted before launch in the 2026-12-12 entry.
4. **The wall stays.** Previews and the production host stay behind an access wall (Cloudflare Access after the move) until Phil separately says production is public. The same rule held for Vercel Authentication.

This supersedes the Vercel parts of the 2026-10-22 (Vercel hosts the web app), 2026-10-28 (preview deploys) and 2026-11-20 (production host) entries. Those entries stay as written. Until [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155) lands, the Vercel setup they describe is still what runs.

Internal names from the 2026-12-12 entry do not change: the Dart package `kindling`, the Firebase project `kindling-prod-7eded`, and the bundle IDs.

### Consequences

- [docs/DEPLOY.md](DEPLOY.md) describes Vercel until [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155) rewrites it for Cloudflare.
- The Vercel project and its secrets are retired after the cutover is verified ([KIN-156](https://informedcrew.atlassian.net/browse/KIN-156)).
- Before cutover, Phil adds `kaiomen.informedcrew.com` to the Firebase authorized domains and to the web API key's referrer allow-list. `kindling.informedcrew.com` stays on both until the redirect is verified.
- **2026-12-18 ([KIN-156](https://informedcrew.atlassian.net/browse/KIN-156)):** the new host is a Worker Custom Domain on `kaiomen-web`, added through the Cloudflare connector with Phil's go-ahead on 2026-12-18. It is kept out of `wrangler.jsonc`, so deploys never touch it and the deploy token needs no Workers Routes permission. The 301 is a Cloudflare Redirect Rule on a proxied placeholder record. See [DEPLOY.md](DEPLOY.md), "Production host".

---

## 2026-12-12 — Rename Kindling to Kaiomen

**Status:** Accepted (Phil, 2026-12-12)
**Jira:** [KIN-149](https://informedcrew.atlassian.net/browse/KIN-149), [KIN-146](https://informedcrew.atlassian.net/browse/KIN-146), epic [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140)

### Context

[KIN-146](https://informedcrew.atlassian.net/browse/KIN-146) checked the name "Kindling" before the production host goes public. Nothing blocked it outright, but the risks stacked up for a reading app that may later be paid:

- **Amazon KINDLE adjacency.** "Kindling" contains "Kindle", in Kindle's own space (reading). Amazon holds live KINDLE registrations in several classes and opposes similar marks.
- **KINDLING marks in classes 9 and 41.** A Class 9 KINDLING filing for parenting apps and publications, and a registered Class 41 KINDLING for ministry blogs.
- **Crowding.** An open-source fiction-writing app on GitHub, several "Kindling" apps in the app stores, and no own domain or handles.

None of this is legal advice.

### Decision

The app is named **Kaiomen** (display "Kaiomen", lowercase id `kaiomen`), pronounced ky-OH-men.

The name comes from the Greek *kaiomene*, "burning", in Luke 24:32: "Did not our heart burn within us, while he talked with us by the way, and while he opened to us the scriptures?" On the road to Emmaus, two disciples say their hearts burned while Jesus walked with them and opened the scriptures. That matches a daily walk through the Bible from Genesis to Revelation, and it keeps the fire theme of the flame icon.

This supersedes the 2026-11-25 decision (recorded in Jira on KIN-146, never in this file) to rename to Zopyron. Zopyron stays only as an optional name for the daily streak meter, which is a separate ticket. Waylamp was considered and shelved.

### What changes, and when

- **PR A ([KIN-149](https://informedcrew.atlassian.net/browse/KIN-149)):** user-facing copy only. The web shell and manifest, the app UI (`AppStrings.appName`), the Android label and iOS `CFBundleDisplayName`, the icon's accessible label, design references, and the docs that describe the product now.
- **PR B (not yet filed):** the production host, the preview alias, the Vercel project name, and the secret names change after Phil chooses a domain. Web guest data is stored per domain, so the domain change in PR B resets local guest data. That is acceptable before launch.

### What stays internal

- The Dart package `kindling` (and every `package:kindling/` import), `KindlingColors`, the `#kindling-boot` overlay ids, and `version.json` `app_name` / `package_name`.
- The Jira key **KIN**, the `kin-ship-loop` command and skill, and every `kin_*` / `kin-*` file name.
- `CHANGELOG.md` (semantic-release owns it) and past entries in this file and in `docs/WHATS_NEW.md`.
- The Firebase project ID `kindling-prod-7eded`, and the bundle IDs and Android `applicationId` (`com.sandiebeach.kindling`). The GitHub repo was renamed separately, from `philga7/kindling` to `philga7/kaiomen` (Phil, 2026-12-14; [KIN-153](https://informedcrew.atlassian.net/browse/KIN-153)). GitHub redirects the old slug.
- The `assets/brand/kindling-icon.*` file names. The artwork does not change.
- Desktop runner titles, macOS `PRODUCT_NAME`, and iOS `CFBundleName` (not shipped; native-later).
- `assets/content/`: the bundled World English Bible uses "kindling" in Proverbs 26:21. That is scripture, not the product name.

### Consequences

- This entry is the decision-log item [KIN-146](https://informedcrew.atlassian.net/browse/KIN-146) was waiting on. KIN-146 closes when this lands.
- Going public under [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140) waits for KIN-149. The host move waits for PR B.

---

## 2026-11-20 — Production host, tagged deploy, and version.json

**Status:** Accepted (Phil, 2026-11-17 for the host and the trigger; 2026-11-20 for the version source, the preview rule, the hold, rollback, and the auth wall)
**Jira:** [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94), [KIN-104](https://informedcrew.atlassian.net/browse/KIN-104), [KIN-138](https://informedcrew.atlassian.net/browse/KIN-138), epic [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140)

### Context

Previews already deploy to `kindling-preview.vercel.app`. `pubspec.yaml` is still `1.0.0+1` because [KIN-70](https://informedcrew.atlassian.net/browse/KIN-70) left that line to the store and deploy process. semantic-release commits `CHANGELOG.md`, `package.json`, and `package-lock.json` only. The latest tag is `v0.12.0`.

### Decision

Phil, 2026-11-17 and 2026-11-20:

1. **Host.** Production is `kindling.informedcrew.com`. It is separate from the preview alias. DNS, the certificate, the Firebase authorized domain, and the API-key referrer restriction are done. The Apple Services ID stays with [KIN-24](https://informedcrew.atlassian.net/browse/KIN-24). [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94) stays open for that leftover.
2. **Trigger.** Production deploys from the semantic-release job in `.github/workflows/release.yml` when that run creates a `v*` tag. A push to `main` still publishes a preview. It does not deploy production. `preview.yml` and `ci.yml` stay preview-only. **Since 2026-12-18 ([KIN-162](https://informedcrew.atlassian.net/browse/KIN-162)):** `release.yml` is gone, and the release and production jobs are in `ci.yml`. `git.deploymentEnabled` stays false.
3. **Hold.** The production job also requires the repository variable `PRODUCTION_DEPLOY` to be `true`. It stays unset until Phil says go, and only after [KIN-103](https://informedcrew.atlassian.net/browse/KIN-103) and [KIN-137](https://informedcrew.atlassian.net/browse/KIN-137) are on `main`. A pull request titled `ci(...)` does not cut a tag.
4. **Version.** A tagged build passes `--build-name` from the tag and `--build-number=0`. `pubspec.yaml` stays `1.0.0+1`. A preview reports the latest reachable `v*` tag, build number `0`, and that commit's sha. `version.json` keeps `app_name`, `package_name`, `version`, `build_number`, and `sha`.
5. **Rollback.** `vercel rollback` (or Instant Rollback) points `kindling.informedcrew.com` at the previous production deployment. It does not move the preview alias.
6. **Wall.** This change does not turn off Vercel Authentication. All deployments stay behind the wall. The production host becomes public only when Phil says so later. The preview alias stays behind the wall.

### Consequences

- The first tagged release after this lands does not go live on its own.
- **2026-12-18:** Phil set `PRODUCTION_DEPLOY` to `true`. Each new release tag now deploys to production.
- QA tells a preview from a release by the sha. Both can show the same `0.x` version until the next tag.

---

## 2026-11-17 — No agent activity on weekday work hours

**Status:** Accepted (Phil). Recorded in `AGENTS.md` and `CLAUDE.md` already; this entry is the decision-log catch-up. [KIN-142](https://informedcrew.atlassian.net/browse/KIN-142) is **Done**.
**Jira:** [KIN-142](https://informedcrew.atlassian.net/browse/KIN-142) (epic [KIN-140](https://informedcrew.atlassian.net/browse/KIN-140))

### Context

Agents were committing, pushing, and commenting during the workday. Claude does not edit this file, so the rule lived in `AGENTS.md` and `CLAUDE.md` without a decision entry.

### Decision

No agent activity Monday to Friday, 9:00am to 6:00pm America/New_York. The zone handles daylight saving. Activity includes commits, pushes, branches, opening or editing pull requests and issues, comments, reviews, merges, Jira writes, and starting scheduled or cloud agent runs. Reading is allowed. A run that starts inside the window stops without acting. Merges happen only after 6:00pm ET on weekdays, or on weekends. Phil can override a specific action by saying so. No workflow enforces this yet.

### Consequences

- Repo skills and `AGENTS.md` remain the procedure. This entry is the record of the choice.
- **2026-12-18 ([KIN-160](https://informedcrew.atlassian.net/browse/KIN-160), Phil):** the automatic Claude Code PR review (`claude-review`) runs at any hour, because it only posts review comments. Building, commits, pushes, merges and Jira writes stay on the clock.

---

## 2026-11-15 — Cursor catch-up records the roadmap; Claude writes What's New

**Status:** Accepted (Phil, 2026-11-15, this wave's catch-up)
**Paused in part since 2026-12-19:** the Cursor steps are inactive until Cursor is back.
**Jira:** [KIN-126](https://informedcrew.atlassian.net/browse/KIN-126), [KIN-129](https://informedcrew.atlassian.net/browse/KIN-129) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)). The same split applies to later Claude TDD waves.

### Context

Claude's TDD pull requests can edit the app, the tests, and `docs/WHATS_NEW.md`. They leave the roadmap, the decision log, the vision, and the repo skills alone. Those files are how the next agent chooses work, and they were falling behind the board after each Claude wave.

### Decision

1. **What's New.** A Claude TDD pull request updates `docs/WHATS_NEW.md` on its own branch, including **No user-visible change.** when that is the truth.
2. **Catch-up.** `docs/ROADMAP.md`, `docs/DECISIONS.md`, `docs/VISION.md`, and the repo skills (`.cursor/skills/`, `CLAUDE.md`, `AGENTS.md`) are updated in a separate Cursor pull request, once per wave. That pull request does not edit What's New again.
3. **VISION.md** changes only when a decision changes product direction. Repo skills stay the source of truth over `.cursor/rules/`.

### Consequences

- [VISION.md](VISION.md) is unchanged by the KIN-126 / KIN-129 wave. The two reading tracks, web-first, and Hive-first stay as they are.

---

## 2026-11-15 — A Cursor agent rebases a stale Claude branch

**Status:** Accepted (Phil, 2026-11-15: match informed-news, with no token change and no workflow change)
**Paused in part since 2026-12-19:** the Cursor steps are inactive until Cursor is back.
**Jira:** [KIN-135](https://informedcrew.atlassian.net/browse/KIN-135) (no epic). Discovered on [PR #55](https://github.com/philga7/kindling/pull/55) ([KIN-129](https://informedcrew.atlassian.net/browse/KIN-129)).

### Context

Claude cannot fetch, merge, or force-push. On PR #55 it merged `main` into the branch, and the app-token push did not start the workflows. An empty Cursor commit was used once to restart checks. That workaround is retired.

### Decision

Phil, 2026-11-15. When a Claude pull request is behind `origin/main` or conflicts with it:

1. **Do not ask @claude.** Claude cannot fetch, merge, or force-push, so another mention will not update the branch.
2. **Cursor rebases.** The project bot launches a short Cursor cloud agent. It rebases the existing branch onto `origin/main`. It keeps every `docs/WHATS_NEW.md` entry from both sides. It changes no behavior.
3. **The push.** The agent pushes with `git push --force-with-lease`. Never a bare `--force`. If the lease fails, it stops.
4. **Checks.** That push comes from Cursor, so CI and the Opus review run on the new head. The run that counts is the one on that head.

No new token. Nothing under `.github/workflows` changes. This is the whole of KIN-135.

### Consequences

- A CI link from before the rebase is stale. The pull request body points at the run on the rebased head.
- The 2026-11-01 line that the Flutter check runs on `claude[bot]` pull requests still stands for a pull request those checks already see. Updating a branch that has fallen behind is this Cursor rebase, not a Claude merge.

---

## 2026-11-15 — The boot overlay follows the system color scheme

**Status:** Accepted (Phil, 2026-11-15)
**Jira:** [KIN-129](https://informedcrew.atlassian.net/browse/KIN-129) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)). The saved theme stays on [KIN-103](https://informedcrew.atlassian.net/browse/KIN-103) (epic [KIN-1](https://informedcrew.atlassian.net/browse/KIN-1)).

### Context

`web/index.html` paints a boot overlay before Flutter starts. The page can read `prefers-color-scheme`. It has no way to read the theme saved in Hive.

### Decision

1. **System setting.** The overlay follows `prefers-color-scheme` only. A dark system setting gets a dark overlay. A light system setting gets a light overlay. Shipped in PR #55 (`61a979c`).
2. **Saved theme.** A reader who saved Light while the device is dark still sees a dark overlay, then the app turns light. That case belongs to [KIN-103](https://informedcrew.atlassian.net/browse/KIN-103), once the saved theme is available to the page. KIN-129 leaves it there.

### Consequences

- [VISION.md](VISION.md) is unchanged. Theme choice stays a setting. This entry covers the moment before Flutter paints.

---

## 2026-11-15 — Reopening completion describes the last finish

**Status:** Accepted (Phil, 2026-11-15)
**Jira:** [KIN-126](https://informedcrew.atlassian.net/browse/KIN-126) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

After a retake that pays nothing, the completion screen says "Already earned. This retake didn't add XP." and hides the +50 and +25 lines. That sentence is stored with the saved result as the last award. Opening the screen again shows the same sentence, because the screen describes the last finish.

### Decision

Phil, 2026-11-15: keep the current behavior. The completion screen describes the last finish, so reopening it after a zero-pay retake still shows "Already earned. This retake didn't add XP." No further code change.

### Consequences

- This refines the 2026-11-14 rule that `/completion/:id` shows the saved result. The saved result includes the last award, so a later visit still shows the already-earned line.
- A first finish that pays 50 or 75 is unchanged.
- [VISION.md](VISION.md) is unchanged.

---

## 2026-11-14 — Quiz XP comes from the saved score

**Status:** Accepted (Phil, 2026-11-14, Saturday night ET)
**Jira:** [KIN-121](https://informedcrew.atlassian.net/browse/KIN-121), [KIN-122](https://informedcrew.atlassian.net/browse/KIN-122) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The completion screen always painted +50 XP, and it learned about a perfect score from `?perfect=1` on the URL. Nothing wrote that score, and Home and Profile stayed at 0 XP. `XPCalculator` already defined 50 for a finish, 25 more for a perfect quiz, and an unused 10 for the first story of the day.

### Decision

Phil's words, quoted. For Q1–3, Q5–7, and A1–A3: "Yes to all of the agent's recommendations on Q1–3, Q5–7 and A1–A3." For Q4, on its own: "Q4: show the saved result for that story and ignore ?perfect=; with no saved result, show no XP lines and award nothing; no redirect."

1. **XP amounts.** Finishing pays 50. Every question correct pays 25 more (75 total). A miss pays 50. The card keeps both lines. The first-story-of-day 10 stays unused.
2. **Retakes.** The saved score is the best correct count. A retake pays only the positive difference. A tie or a worse score pays nothing and does not replace the saved best.
3. **Refresh and direct links.** `/completion/:id` shows the saved result for that story and ignores `?perfect=`. With no saved result it shows no XP lines and awards nothing. It does not redirect.
4. **Big Story progress.** Finishing the quiz does not mark the story started or finished. Home stays at 0% and Start until a separate progress story exists.
5. **Where it is stored.** Best results live in Hive box `quiz_results`, type id 4, record key `current`. That does not use `BigStoryProgress.quizScores` (type id 2). XP is added only through the existing XP provider.
6. **Who awards.** The quiz-finish write calls `awardXp` once. The completion screen only displays the saved result.

### Consequences

- This replaces the 2026-11-04 line that the sample +50 and +25 stay as a follow-up. Those lines now follow the saved result.
- Reopening that screen after a zero-pay retake is decided on 2026-11-15: it keeps "Already earned. This retake didn't add XP.", because the screen describes the last finish.
- [VISION.md](VISION.md) is unchanged. The amounts and the retake rule do not change the product direction.

---

## 2026-11-13 — Opus reviews, Sonnet builds, a PR-title check, squash-only merges

**Status:** Accepted (Phil, 2026-11-13)
**Jira:** [KIN-124](https://informedcrew.atlassian.net/browse/KIN-124) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

Automatic PR review and the Claude builder job shared one Sonnet model. Review quality benefits from Opus while builds should stay on Sonnet for speed and cost. PR titles were not checked automatically, so bad squash titles could reach `main` and confuse semantic-release. The 2026-11-03 split (Claude squash, Cursor rebase) added merge friction; squash-only simplifies the gate and matches how semantic-release reads the squash subject.

### Decision

1. **Models.** Automatic review uses `claude-opus-5-5`. Builds stay `claude-sonnet-5-5`.
2. **Review job.** Two passes, comments only. Allowed bots: `cursor[bot],claude[bot],github-actions[bot]`, never `*`. The review workflow does not run on `edited`.
3. **PR title check.** A workflow named `PR title` runs on pull request open, edit, synchronize, and reopen. A Node script validates the title; the workflow passes it only via `PR_TITLE`.
4. **Builder workflow (`claude.yml`).** Drops `issues: assigned` and draft guards. Adds `pull_request_review` submitted and `COLLABORATOR` author association, plus `actions: read`. Follow-up commits push only `git push origin HEAD` or `git push -u origin HEAD`.
5. **Squash-only merges.** Every pull request merges with `gh pr merge <n> --squash --delete-branch`. The squash title is what semantic-release reads, so it carries the bump type and every KIN key. Multi-ticket branches still use one commit per ticket; the squash title names every key. This supersedes the 2026-11-03 split (Claude squash, Cursor rebase) and the 2026-10-22 rule that single-ticket pull requests squash and multi-ticket pull requests rebase.
6. **Ruleset.** No ruleset in this change. Phil may add one later by hand (0 approvals, last-push approval off, squash-only, `PR title` required). [KIN-73](https://informedcrew.atlassian.net/browse/KIN-73) stays deferred.
7. **VISION.md** is unchanged.

### Consequences

- [CLAUDE.md](../CLAUDE.md) "When reviewing a PR" opens with the two-pass order. [CONTRIBUTING.md](../CONTRIBUTING.md) and [kin-ship-loop](../.cursor/skills/kin-ship-loop/SKILL.md) document squash-only merges.
- Historical merge-gate sentences that say "Claude pull requests squash" and "Cursor pull requests rebase" stay in this file for audit; they carry "Superseded 2026-11-13: every pull request squashes." where noted below.

---

## 2026-11-04 — Completion goes home, and Home says Start at 0%

**Status:** Accepted (Phil, 2026-11-04 5:04 PM ET: "Yes to all.")
**Jira:** [KIN-112](https://informedcrew.atlassian.net/browse/KIN-112) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The completion screen still showed a sample 47-day streak and a button to Story 2. Story 2 is not the shared sample, so that button opened a not-found page. Home's Big Story button still said Continue while the bar sat at 0% and nothing saved Big Story progress. The 2026-10-31 decision had left that label as Continue until this ticket.

### Decision

Phil's words for each question below, quoted: "Yes to all."

1. **Next story.** One button, label Return Home, route `/home`. No `/story/2`, and no reopen of `/story/1`.
2. **Streak.** Show the real streak from the streak provider, including 0 for a fresh guest, using the same `AppStrings.streakDays` copy as Home (`0 days`, `1 day`, `2 days`). Do not keep a separate "N-day streak" string.
3. **Start vs Continue.** The labels are Start and Continue. Started means the Big Story bar is above 0%. At 0% the button says Start. Continue appears only after that. This replaces the 2026-10-31 line that the Continue label stays Continue. Do not build progress storage in this change. Continue cannot show until that storage exists.
4. **Smoke.** This change stays on widget tests. No new completion or Home smoke cases. Existing smoke still runs, and it stays advisory.
5. **Ship-loop rider.** `.cursor/skills/kin-ship-loop/SKILL.md` requires a Cursor or Claude tag per ticket, a split proposal, and the KIN-119 wording: builders never merge; Phil's "ship it" with checks green.
6. **Roadmap.** KIN-118 and KIN-119 are marked Done here, matching Jira. Jira itself is not moved by that edit.
7. **Sample XP.** The completion screen's +50 XP and +25 bonus for a perfect score stay. They are a follow-up, not this change.

### Consequences

- [VISION.md](VISION.md) is unchanged. The product is still a 50-story Big Story once a catalog exists. This pass does not change that direction.
- Home says Start for every reader until Big Story progress is saved.
- The sample reward lines remain on the completion screen.

---

## 2026-11-01 — Claude builds small TDD tickets; Cursor keeps SDD

**Status:** Accepted (Phil, 2026-11-01 10:10 PM ET: "Yes to all." That covers grill items 1, 2, 6, and 8. At 10:11 PM ET, one by one: 3 yes, 4 yes, 5 yes, 7 yes. Item 7 was revised on 2026-11-03: the merge gate is process, not a ruleset.)
**Paused in part since 2026-12-19:** the Cursor steps are inactive until Cursor is back.
**Jira:** [KIN-113](https://informedcrew.atlassian.net/browse/KIN-113), [KIN-114](https://informedcrew.atlassian.net/browse/KIN-114), [KIN-115](https://informedcrew.atlassian.net/browse/KIN-115), [KIN-116](https://informedcrew.atlassian.net/browse/KIN-116), [KIN-117](https://informedcrew.atlassian.net/browse/KIN-117), [KIN-119](https://informedcrew.atlassian.net/browse/KIN-119) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

Claude can review a pull request. It could not build from a GitHub issue, and an `@claude` mention on a pull request lived on the review workflow. Small TDD tickets should be able to go to Claude. Larger, multi-area work stays with Cursor. A green branch must not land on `main` until Phil says "ship it".

### Decision

Phil's answers, quoted:

1. **Where the job lives.** Phil: "Yes." `claude.yml` owns every `@claude` mention. `claude-review.yml` keeps only the automatic review job, which runs on `pull_request`.
2. **Who can start a run.** Phil: "Yes." `issues` opened and assigned, plus `issue_comment` and `pull_request_review_comment`, only when the text contains `@claude` and `author_association` is OWNER or MEMBER. One concurrency group per issue or pull request, so one mention is one run. Bots do not start a run.
3. **Credential.** Phil: "Yes." The build job reuses `secrets.CLAUDE_CODE_OAUTH_TOKEN` by name. No new secret. The value is never echoed.
4. **Permissions and author.** Phil: "Yes." The build job gets `contents: write`, `pull-requests: write`, `issues: write`, and `id-token: write`. It opens the pull request with the Claude app token, so the author is `claude[bot]`. No personal token, and `GITHUB_TOKEN` is not used as Phil.
5. **Tools.** Phil: "Yes." Claude may run `flutter analyze`, `flutter test`, `gh pr create`, git add/commit/push on its own branch, and file edits. Claude may not merge, approve, use curl, npx, or npm, run `flutter pub add` or `flutter pub upgrade`, push to `main`, run `flutter build web`, or read `VERCEL_*` secrets. CI runs the web build.
6. **Model and time.** Phil: "Yes." The model is `claude-sonnet-5-5`, the same as review. The build job times out at 30 minutes.
7. **Merge gate.** Phil, 2026-11-03: no GitHub Pro. The repo is private on GitHub Free, so there are no rulesets and nothing on the repo can block a merge. The gate is process, the same as informed-news. A builder (Cursor or @claude) opens the pull request and never merges. kindling Bot checks CI, the test plan, and the acceptance criteria, and brings Phil the link. Merge only when Phil says "ship it" and the required checks are green. No GitHub approval is required. Claude pull requests squash. Cursor pull requests rebase. Superseded 2026-11-13: every pull request squashes. After the merge, the GitHub issue is closed and Jira is moved to Done. Anything under `.github/workflows` goes to Cursor, not Claude. This replaces the ruleset plan from earlier the same day, and the 2026-10-22 rule that single-ticket pull requests squash and multi-ticket pull requests rebase. Superseded 2026-11-13: every pull request squashes.
8. **CI on Claude's pull requests.** Phil: "Yes." The Flutter check runs on `claude[bot]` pull requests the same way it runs on Cursor pull requests. Preview and smoke stay limited to same-repo pull requests. Nothing changes about how `VERCEL_AUTOMATION_BYPASS_SECRET` is sent, or which hosts receive it.

The 2026-10-22 review decision still holds for automatic review. Its mention-on-the-review-workflow line is replaced by item 1 here.

### Consequences

- Small TDD work can be a GitHub issue that starts with `@claude`. Cursor still does SDD and multi-area work.
- [KIN-117](https://informedcrew.atlassian.net/browse/KIN-117) is the smoke issue Phil runs after merge. This change does not open that issue.
- The merge gate is that process. [KIN-73](https://informedcrew.atlassian.net/browse/KIN-73) stays deferred. This decision adds no ruleset and no bypass actor.

---

## 2026-10-31 — One shared story sample and a guest zero state

**Status:** Accepted (Phil, 2026-10-31: "Yes to all; yes 13." and "one shared sample, 1 of 1, /story/1 only, until a real catalog exists.")
**Jira:** [KIN-107](https://informedcrew.atlassian.net/browse/KIN-107), [KIN-109](https://informedcrew.atlassian.net/browse/KIN-109) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

Home said Story 12 of 50 and opened `/story/12`, while the reader said The Arrival, Story 1 of 50. A fresh guest also saw another person's stats: Alex S., 47 days, Lvl 14, and earned milestones. There is still no Big Story catalog and no saved reading history beyond streak and XP.

### Decision

1. **Shared sample (KIN-107).** One const, id `1`, title The Arrival, number 1, total 1, part label "Part 1: The Protagonist". Home and the reader both read it. Only `/story/1` opens it. The Home progress bar stays at 0% until a progress provider exists. The Continue label stayed Continue until the 2026-11-04 decision (KIN-112), which says Start at 0%. The part label and the quiz link stay.
2. **Guest zero state (KIN-109).** Empty Hive shows Guest, Seeker, 0 XP, 500 XP to Sojourner, and a streak of 0. The level chip is the tier name. There is no numeric level. The distance label uses `xpToNextLevel` and the next tier name, so 120 XP reads "380 XP to Sojourner". The Active pill is hidden at 0. The activity grid fills only a stored reading date (`lastReadDate`); a fresh guest has none. The milestone list is removed from the app until KIN-28–31. `user_profile.dart` has no name field, so the label is Guest.
3. **VISION.md** is unchanged. The product is still two tracks, including a 50-story Big Story once that catalog exists. This pass does not change that direction.

### Consequences

- Home and `/story/1` agree. `/story/12` stays a not-found page. The Home action label is Start at 0% as of 2026-11-04.
- Sample persona copy is gone from `lib/`. Milestones return with the gamification UI, not before.

---

## 2026-10-30 — Web accessibility pass and preview-walk fixes

**Status:** Accepted (Phil, 2026-10-30)
**Jira:** [KIN-92](https://informedcrew.atlassian.net/browse/KIN-92), [KIN-106](https://informedcrew.atlassian.net/browse/KIN-106), [KIN-108](https://informedcrew.atlassian.net/browse/KIN-108), [KIN-110](https://informedcrew.atlassian.net/browse/KIN-110), [KIN-111](https://informedcrew.atlassian.net/browse/KIN-111) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The wide-screen rail was missing from the web accessibility tree. Flutter web leaves semantics off until something clicks `flt-semantics-placeholder`. A preview walk on 2026-10-29 also found the rest-day step overflowing a desktop window, every story id rendering the same sample, a Discipline quote from the wrong chapter, and Begin Reading ignoring a tap while the book index was still loading.

### Decision

1. **Rail.** The wide screen still shows a side column of Big Story, Discipline, and Profile. Flutter web does not put that column in the accessibility tree, including a `NavigationRail` and hand-authored tab nodes in that column. A normal `NavigationBar` does. On a wide window that bar stays in the page, under the content, so a screen reader gets three tabs. The smoke checks those three tabs at 1440. Since 2026-12-19 (KIN-164) it is a slim bar under the content column.
2. **Semantics default.** Leave semantics off at boot. Assistive tech and the smoke turn them on. Do not call `SemanticsBinding.ensureSemantics` for every reader.
3. **Settings highlight.** While `/profile` or `/profile/settings` is the location, the highlighted tab is Profile, including when Settings was opened from the reader. Back still returns to the reader.
4. **Focus.** Buttons, icon buttons, the rail, and the bar use an amber focus overlay from `AppTheme`. Story map is not a screen, so this pass does not add one. The streak block is the Home section. (Dark mode: see 2026-12-30.)
5. **Contrast.** Body pairs that already meet WCAG AA stay. The dark Active chip uses `AppColors.activeChipDark` (`#7A6A5C`): parchment type is about 4.8:1, and the fill is about 3.5:1 against `parchmentDark`. Brand amber, gold, and rose pairs stay the recorded exceptions. [KIN-47](https://informedcrew.atlassian.net/browse/KIN-47) covers the rest of dark mode: see 2026-12-30.
6. **Icon buttons.** Every `IconButton` in `lib/` has a tooltip or a semantics label. A repo test fails when one does not.
7. **Meta tags.** Title stays Kindling. Description stays "Kindling — a gamified Bible reading app for curious, unchurched Gen Z." Open Graph and Twitter title and description match that. No `og:image`. No canonical URL until [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94). Nothing in `index.html` names a preview host.
8. **Rest day (KIN-106).** Cap the day circles and center the step at 480px wide so the choice sits above Get Started at 1440x900. Sunday stays the visible initial selection, matching the settings default. This pass does not save the day ([KIN-103](https://informedcrew.atlassian.net/browse/KIN-103)).
9. **Unknown story (KIN-108).** Only `/story/1` opens the sample. Any other id shows "Couldn't open this story." and Back to home, including after reload. A general not-found page for other unknown routes is not in this pass.
10. **Discipline quote (KIN-110).** The Home card quotes the first verse of the chapter it shows. The "6 min" chip stays.
11. **Begin Reading (KIN-111).** The button stays enabled before the book index loads and opens the chapter from the saved book name, so the first tap is not dropped.
12. **VISION.md** is unchanged. Web-first, Hive-first, and the two reading tracks are the same.

### Consequences

- Home's Continue still points at `/story/12` until [KIN-107](https://informedcrew.atlassian.net/browse/KIN-107). After this pass, that address shows the story not-found state. KIN-107 makes Home and the reader agree on Story 1 of 1.
- Sample profile stats stay until [KIN-109](https://informedcrew.atlassian.net/browse/KIN-109).

---

## 2026-10-29 — Browser smoke for the Flutter web app

**Status:** Accepted (Phil, 2026-10-29)  
**Jira:** [KIN-87](https://informedcrew.atlassian.net/browse/KIN-87) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The web app could be built in CI and opened by hand. Nothing asserted boot, the onboarding gate, or a chapter in a browser. The stable preview alias is also a moving target: it follows whichever preview finished last, and it is behind Vercel Authentication again.

### Decision

1. **Harness.** One Playwright command, `tool/smoke_web.sh [base-url]`. No URL serves local `build/web` on a port the command chooses. The `/agent-browser` skill points at that command. The upstream agent-browser CLI stub is superseded.
2. **Target.** CI runs the command after that run's preview deploy. It sends `VERCEL_AUTOMATION_BYPASS_SECRET` only as the `x-vercel-protection-bypass` header, plus `x-vercel-set-bypass-cookie`, inside a fresh browser context. The secret is not a query parameter. There is no HAR and no Playwright trace. When the secret or the preview URL is missing, the command smokes the local build. Before a remote run it reads `/version.json` and stops when `sha` is not this commit.
3. **Alias.** `kindling-preview.vercel.app` stays behind Vercel Authentication. It is not a public origin. This supersedes point 4 of the 2026-10-28 preview entry, and it supersedes that entry's ruling-out of a Protection Bypass secret. Per-PR URLs stay protected. Smoke uses the run's own URL because a parallel deploy can re-point the alias mid-run.
4. **What a pass covers.** Boot, the onboarding gate, the `/profile` deep link, Genesis 1 cold and warm at 390px, the light and dark gutter at 1440px, and the host checks (the shell for a deep link, JavaScript for `main.dart.js`, a missing asset not served as HTML). Chromium runs the pass twice, each time in a new context with empty storage. WebKit is best-effort. Semantics are enabled only in the smoke, by clicking `flt-semantics-placeholder`.
5. **Firebase.** `Firebase.initializeApp` on boot is allowed. An Auth sign-in or a Firestore write fails the smoke. The script does not sign in. **Since 2026-12-25 ([KIN-26](https://informedcrew.atlassian.net/browse/KIN-26)):** the silent guest sign-up after onboarding is expected. The smoke blocks it, so CI creates no accounts, and fails if it comes early or never comes. Any other sign-in still fails.
6. **Hosting.** The SPA rewrite matches extensionless paths, so a missing file such as `/assets/nope.json` is a 404. `version.json` carries the commit `sha`. Cache-Control is recorded for `/`, `main.dart.js`, and one book JSON, and is not changed here.
7. **CI.** The smoke job is advisory (`continue-on-error`) until [KIN-73](https://informedcrew.atlassian.net/browse/KIN-73). Vercel deploy steps are `continue-on-error` so an outage does not fail the Flutter analyze job. The alias step runs before the preview comment.
8. **Color guard.** A repo test bans new light-only `AppColors` surface and body tokens under `lib/features`. Existing sample and brand sites stay allowlisted. `app_button.dart` and `app_card.dart` are empty. This pass does not repaint screens.
9. **Settings writes.** Sabbath day, notification time, reading plan, and the settings single-writer are a separate proposed ticket. They are not [KIN-67](https://informedcrew.atlassian.net/browse/KIN-67).

Screenshots and those response headers are CI artifacts. [VISION.md](VISION.md) is unchanged: web-first, Hive-first, and the two reading tracks are the same.

### Consequences

- Agents run `tool/smoke_web.sh` instead of the old browser stub.
- The 2026-10-28 preview entry's public-alias exception no longer applies.

---

## 2026-10-28 — Preview deploys to Vercel with a stable alias

**Status:** Accepted (Phil, 2026-10-28). Point 4 and the Protection Bypass ruling are superseded by the 2026-10-29 browser-smoke entry.  
**Jira:** [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The 2026-10-22 hosting decision already chose Vercel for the Flutter web app and GitHub Actions for the build. This entry records how preview deploys actually run, including the stable alias and who can open it. Phil's words for the whole grill, including this shape, were "All yes."

### Decision

1. GitHub Actions builds `flutter build web --release` on Flutter 3.44.5 and deploys with the Vercel CLI (`vercel pull --environment=preview`, `vercel build`, `vercel deploy --prebuilt`). Vercel Git builds are off (`git.deploymentEnabled: false`). The build stays on the same Flutter pin as CI, which rules out Vercel building Flutter and rules out a second Flutter version.
2. The GitHub secret name is `VERCEL_KINDLING_TOKEN`, with `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID`. This replaces the `VERCEL_TOKEN` name written in the 2026-10-22 entry. That older entry's bullets stay as written. The new name is the only token secret this workflow reads, so a generic `VERCEL_TOKEN` is not created for Kindling.
3. Every same-repo pull request gets a preview behind Vercel Authentication. The URL is one sticky comment. Forks are not deployed, because a fork workflow must not receive these secrets. Pushes to `main` also publish a preview, because there is no production deploy yet.
4. `kindling-preview.vercel.app` is re-pointed at the latest of those previews. On 2026-10-28 the alias was going to be the one public exception, via a Deployment Protection Exception. As of 2026-10-29 the alias is behind Vercel Authentication again, same as per-PR URLs, and it is not a public origin. Automation uses the bypass secret in the 2026-10-29 entry. Per-PR URLs stay behind Vercel Authentication.
5. Per-PR URLs are guest-only because Firebase Auth authorized domains take no wildcards. Phil has already added `kindling-preview.vercel.app` to the authorized domains for `kindling-prod-7eded` and to the Apple Services ID for Kindling web. Google and Apple sign-in therefore work on the stable alias and not on a fresh per-PR host.
6. Production is not in this change. It waits on [KIN-58](https://informedcrew.atlassian.net/browse/KIN-58) and on the domain from [KIN-94](https://informedcrew.atlassian.net/browse/KIN-94). Shipping production from `main` now would put the app on a public origin before security rules and before the production hostname is chosen.

Ruled out in this change: production from `main`, unprotecting per-PR URLs, and Vercel Git builds. A Protection Bypass secret was ruled out here and adopted on 2026-10-29 for smoke only.

### Consequences

Operator steps live in [docs/DEPLOY.md](DEPLOY.md). Smoke uses the run's own preview URL and the bypass secret, not the stable alias. Referrer restrictions on the web API key stay an operator step before production. An early Git deployment of this branch became production before the config landed, Vercel Authentication was then set to all deployments, and Phil disconnects Git and deletes those deployments.

---

## 2026-10-27 — Light and dark theme across the app

**Status:** Accepted (Phil, 2026-10-27)  
**Jira:** [KIN-102](https://informedcrew.atlassian.net/browse/KIN-102) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

`ThemeMode.system` was already the default and `AppTheme.dark` already existed, but screens and the shell painted light `AppColors` directly. On a system-dark browser at a wide width, the shell gutter used `parchmentDark` beside light screens. KIN-79 pinned the shell scaffold to `AppColors.parchment` to hide that band.

### Decision

1. **Theme-aware screens.** Every screen and the shell take surfaces and body text from `KindlingColors`, which follows `ThemeData.brightness`. Light, dark, and system all use the same pairs. The KIN-79 parchment pin on the shell scaffold is removed.
2. **Palette.** Keep the existing dark tokens: scaffold `parchmentDark` `#171614`, card `cardDark` `#252320`, surface `surfaceDark` `#1C1B19`, primary `amberLight` `#D4956A`. Body text on dark is parchment `#F7F6F2`. Secondary text on dark is the new token `textSecondaryDark` `#A39E96`. Accent colors stay on one hex in both themes (`amber`, `streakOrange`, `xpGold`, `sabbathGold`, `correctGreen`, `wrongRose`).
3. **Default.** A missing Hive theme value stays `ThemeMode.system`. A saved light or dark value wins.
4. **Hive.** Appearance reads `UserSettings.theme` synchronously and writes it when the reader changes the control. That read does not block the onboarding gate or the first chapter. Sabbath day, notification time, reading plan, and the settings single-writer are a separate ticket proposed with the browser-smoke work. They are not part of KIN-67.
5. **Browser chrome.** The HTML boot splash and the manifest `theme_color` / `background_color` stay parchment and amber (KIN-81). The Flutter canvas follows the in-app theme.
6. **Samples that stay literal.** The Settings Light and Dark chips show parchment and `parchmentDark` as pictures of those modes. Apple and Google buttons keep their brand fills. White (or parchment) type on amber, streak orange, and Sabbath gold stays put. The Home "Active" chip stays dark ink with parchment type.
7. **VISION.md** is unchanged. Web-first, Hive-first, and the two reading tracks are the same.

### Consequences

- Body text pairs that meet WCAG AA: `#1A1714` on parchment (16.5:1), parchment on `parchmentDark` (16.7:1), `#6B6560` on parchment (5.3:1), `#A39E96` on `parchmentDark` (6.8:1) and on `cardDark` (5.9:1).
- Pairs that miss AA for body text stay as they are and are noted for [KIN-92](https://informedcrew.atlassian.net/browse/KIN-92): amber on parchment (3.1:1, verse numbers and amber headings), white on amber (3.4:1, button labels; passes large text), white on `amberLight` (2.5:1), streak orange / XP gold / Sabbath gold / wrong rose on parchment, and `correctGreen` on `parchmentDark` (3.5:1).
- A system-dark browser still shows a parchment splash until Flutter draws.

---

## 2026-10-27 — Bible text loads one book at a time

**Status:** Accepted (Phil, 2026-10-27)  
**Jira:** [KIN-84](https://informedcrew.atlassian.net/browse/KIN-84) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

The Discipline reader previously parsed the full bundled `web_bible.json` (~4.7 MB) on first use. On web that blocked the main thread long enough to feel sluggish when opening a chapter.

### Decision

1. **Split format:** `assets/content/discipline/web_bible_index.json` lists books; each book is `assets/content/discipline/books/<slug>.json`. The monolithic `web_bible.json` stays in git as the regeneration source and is **not** a Flutter runtime asset. Regenerate with `dart run tool/split_web_bible.dart`; `test/repo/web_bible_split_test.dart` guards the split.
2. **Loader:** `loadBooks` reads only the index (catalog). Opening a chapter loads and parses that book’s JSON. The KIN-69 builder pipeline is unchanged.
3. **Cache:** In-memory LRU of three parsed books. Raw bytes come from the Flutter asset bundle. Bible text is not stored in Hive. A later chapter in a book already in that LRU does not read the file again. A full page reload parses the book again from the asset bytes.
4. **Parse on the main thread** — no web worker for MVP. Measured on Dart **3.12.2** with `jsonDecode` in a fresh VM process (three runs each): full `web_bible.json` (4,724,453 bytes) **42.50 / 50.37 / 42.29 ms**; Psalms alone (280,115 bytes) **15.35 / 15.73 / 14.84 ms**; Mark alone (91,466 bytes) **8.88 / 9.11 / 8.63 ms**. Warmed in-process median of seven runs after one warmup: full file **24.87 ms**, Psalms **1.29 ms**, Mark **0.35 ms**. Psalms cold (~15 ms) is inside the ~16 ms per-book budget, so **one file per book** (no chapter-level shards).
5. **Offline:** Book files are bundled, so the app does not fetch Bible text from the network. The Flutter 3.44.5 release build's `flutter_service_worker.js` only unregisters itself and does not precache assets (Flutter has deprecated that worker). This change does not add a cache worker. A refresh with no network is therefore not guaranteed yet; that shell is [KIN-91](https://informedcrew.atlassian.net/browse/KIN-91). Within one visit, the LRU covers the last three books.
6. **Mobile** uses the same loader. [VISION.md](VISION.md) is unchanged: bundled local text, no network source of truth.

### Consequences

- First chapter open in a visit parses one book. Opening that book again in the same visit skips the file read while it is still one of the three cached books.
- Lazy-load perf work for web is Done under KIN-84; shell precache policy remains KIN-91.

---

## 2026-10-27 — Browser storage persistence and guest durability nudge

**Status:** Accepted (Phil, 2026-10-27)  
**Jira:** [KIN-85](https://informedcrew.atlassian.net/browse/KIN-85) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)); onboarding-write rider from [KIN-67](https://informedcrew.atlassian.net/browse/KIN-67)

### Context

Safari can evict IndexedDB (Hive on web) after roughly seven days without a visit. Chrome is more durable. Guests have no account sync yet ([KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)–[KIN-27](https://informedcrew.atlassian.net/browse/KIN-27), [KIN-18](https://informedcrew.atlassian.net/browse/KIN-18)). `navigator.storage.persist()` can ask the browser to keep data, but it is not a guarantee—especially on Safari.

### Decision

1. **When to call `persist()`:** right after onboarding completes (a user gesture). Fire-and-forget; never block the exit to Home or the first read.
2. **Record the outcome** in Hive settings as `granted` / `denied` / `unsupported` (throws and non-web → `unsupported`). No false promise of immortal guest storage.
3. **Guest nudge:** until auth can distinguish signed-in users, treat everyone post-onboarding as a guest. Profile always shows a non-dismissible card. Home shows a dismissible banner after three completed Discipline chapters; after dismiss, re-show at most every seven days while still a guest. CTA → `/sign-in` with honest copy (accounts not wired yet).
4. **Onboarding write failures:** `OnboardingNotifier.complete()` catches a failed `onboarding_complete` write, reports via `FlutterError.reportError`, and leaves state incomplete so the gate can re-show. Rest of KIN-67 stays deferred.
5. **Safari/web limits:** document that guest progress is device-local; Safari may clear storage after ~7 days idle; `persist()` is best-effort; durable progress requires a signed-in account and sync (later tickets).

### Consequences

- Web-only bridge via conditional import (`package:web`); VM tests use a fake/stub.
- VISION.md unchanged: Hive-first and web-first already cover this; no product-direction change.

---

## 2026-10-26 — Plain-English changelog beside the generated release notes

**Status:** Accepted (Phil, 2026-10-26; aligned with informed-news 2026-10-27)

### Context

Release notes in `CHANGELOG.md` are generated from commit subjects for maintainers. Someone following Kindling needs a short record in everyday language. The file was first named `docs/CHANGES.md`. informed-news uses `docs/WHATS_NEW.md` for the same job.

### Decision

1. `docs/WHATS_NEW.md` is that record, matching informed-news. It was renamed from `docs/CHANGES.md` so both projects use the same name. Newest first. One dated heading per pull request (`## YYYY-MM-DD`), with an optional one-line lead and a few short bullets, written for a Kindling reader: plain words, no commit types, ticket keys, or code names. The v0.1.0–v0.6.0 backfill keeps its existing headings.
2. This is not the release log. Releases are recorded in `CHANGELOG.md` by semantic-release. Nobody hand-edits `CHANGELOG.md` to mirror these notes. The release config stays generated.
3. Every `/kin-ship-loop` pull request adds one dated entry on the same branch as the code, before push. An internal-only pull request writes **No user-visible change.**

### Consequences

- The ship loop updates `docs/WHATS_NEW.md` in the same change as the work.
- `CLAUDE.md` and `AGENTS.md` point at the file where they list docs or ship steps.

---

## 2026-10-25 — Streak/XP providers: Hive-first stats, Grace Reset, icon check tolerance

**Status:** Accepted  
**Jira:** [KIN-13](https://informedcrew.atlassian.net/browse/KIN-13), [KIN-14](https://informedcrew.atlassian.net/browse/KIN-14), [KIN-96](https://informedcrew.atlassian.net/browse/KIN-96) (relates [KIN-97](https://informedcrew.atlassian.net/browse/KIN-97)); Phil decisions Oct 25, 2026 — do not re-grill.

### Context

Closing the vertical-slice gamification providers after DateUtils / XPCalculator / UserStats / LocalStoreService landed. Firestore sync ([KIN-18](https://informedcrew.atlassian.net/browse/KIN-18)) and security rules ([KIN-58](https://informedcrew.atlassian.net/browse/KIN-58)) are not ready. Brand icon CI ([KIN-96](https://informedcrew.atlassian.net/browse/KIN-96)) needed a compare policy that survives macOS vs Linux resvg drift.

### Decision

1. **Firestore:** device-only (Hive) for now, with a no-op sync seam for KIN-18. No Firestore writes before KIN-58.
2. **Shared stats:** a single owner — `StatsNotifier` — is the only writer of streak and XP fields. Streak and XP providers write through it.
3. **Grace Reset:** user-invoked only when `DateUtils.isGraceResetEligible`; never automatic. Invoking preserves the streak without adding a day and increments `grace_resets_used`.
4. **Sabbath:** reading on the Sabbath increments the streak like any other day. A missed Sabbath only preserves it.
5. **Day boundary:** device-local midnight via `DateUtils.calendarDay`. Tests cover DST spring/fall transitions.
6. **Milestones:** the streak provider exposes the reached milestone (7 / 30 / 100 / 365). No celebration animation here ([KIN-4](https://informedcrew.atlassian.net/browse/KIN-4)).
7. **KIN-96 icon check:** per-pixel RGB compare with tolerance **±2 per channel** (`PIXEL_TOLERANCE = 2` in `tool/brand_icons/generate.mjs`), not PNG byte identity. Threshold also documented in `assets/brand/README.md`.

### Consequences

- `StreakProvider` is an `AsyncNotifier`; `XPProvider` is a thin `Notifier` over `XPCalculator`.
- CI runs `npm ci && npm run check` in `tool/brand_icons` (npm-cached) and fails on stale or mismatched icons.
- Real Firestore sync remains KIN-18 after KIN-58.

---

## 2026-10-26 — Responsive shell, path URLs and the onboarding gate

**Status:** Accepted (Phil, 2026-10-26)  
**Jira:** [KIN-79](https://informedcrew.atlassian.net/browse/KIN-79), [KIN-80](https://informedcrew.atlassian.net/browse/KIN-80) (epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75))

### Context

Home and Profile each drew their own bottom nav, the Discipline tab only pushed a chapter, and the router was a flat list with no first-launch gate. On Flutter web the app also needs real URLs: deep links, refresh, and browser back/forward.

### Decision

1. **Breakpoints follow the Material 3 window classes:** compact below 600 px, medium 600–839 px, expanded from 840 px, measured on window width (`lib/core/constants/breakpoints.dart`). Compact gets a bottom `NavigationBar`. Medium and expanded get a `NavigationRail` with labels always shown.
2. **On medium and expanded, content sits in a centred column capped at 720 px.** Ultra-wide screens never stretch it edge to edge.
3. **One shell owns navigation.** `StatefulShellRoute.indexedStack` has three branches: Big Story (`/home`), Discipline (`/discipline`, which resolves to `/chapter/:book/:chapter` for the current chapter) and Profile (`/profile`, with settings at `/profile/settings`). Each tab keeps its own stack. Story, quiz, completion, sign-in and onboarding are full-screen above the shell. `AppShell` (`lib/shared/widgets/app_shell.dart`) renders the nav, and feature screens no longer draw their own.
4. **Path URLs.** `usePathUrlStrategy()` runs and `GoRouter.optionURLReflectsImperativeAPIs` is set in `main()`, so `push` updates the address bar too. Unknown paths go to `/home`. Hosting must rewrite every path to `index.html`, which [KIN-83](https://informedcrew.atlassian.net/browse/KIN-83) adds on Vercel.
5. **Onboarding gate.** `UserSettings.onboardingComplete` (Hive settings box, key `onboarding_complete`) is read synchronously in the top-level redirect. The redirect never waits on Firebase or auth. Before onboarding, any route outside `/onboarding/*` and `/sign-in` goes to Welcome, carrying the original location as `?from=`. Onboarding completes on the Sabbath step ("Get Started" or "No thanks") or on a successful sign-in or guest continue. The app then returns to `from` only if it is a safe in-app path, and otherwise to `/home`.
6. **The redirect is a pure function (`appRedirect`).** Guest vs signed-in state ([KIN-24](https://informedcrew.atlassian.net/browse/KIN-24)–[KIN-27](https://informedcrew.atlassian.net/browse/KIN-27)) becomes one more input when auth lands.

### Consequences

- A returning user whose browser storage was cleared sees onboarding again. Durable progress comes from storage persistence and the guest-to-account upgrade ([KIN-85](https://informedcrew.atlassian.net/browse/KIN-85)).
- Without the SPA rewrite, a refresh on any path other than `/` returns 404 from the host. Local `flutter run -d chrome` is unaffected.
- The placeholder streak badge on the old Discipline tab is gone. A real badge needs a slot in `AppShell` when gamification UI lands ([KIN-28](https://informedcrew.atlassian.net/browse/KIN-28)–[KIN-31](https://informedcrew.atlassian.net/browse/KIN-31)).

### Rejected alternatives

- A two-way split (one breakpoint): it leaves tablets and small laptops with either a stretched bottom bar or a rail on large phones.
- Hash URLs (`/#/home`): they need no rewrite, but they are uglier to share and the rewrite is a one-line Vercel config.
- A plain `ShellRoute`: tabs would lose their stacks when you switch.

---

## 2026-10-25 — Final Kindling app icon; interim mark retired

**Status:** Accepted  
**Jira:** [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48) (epic [KIN-9](https://informedcrew.atlassian.net/browse/KIN-9))

### Context

[KIN-81](https://informedcrew.atlassian.net/browse/KIN-81) shipped an interim web mark so the PWA shell had icons before the final design existed.

### Decision

1. The final icon was chosen Oct 25, 2026: amber `#C17D3C` background, cream `#F7F6F2` outer flame, `#D4956A` inner flame, `#1A1714` crossed sticks.
2. The source is `assets/brand/kindling-icon.svg`.
3. Every raster is generated by `tool/brand_icons` with a pinned rasterizer (resvg). No hand exports.
4. Maskable icons inset the mark 10% per side on an amber full-bleed.
5. This ticket is web-only; native icon sets stay on [KIN-49](https://informedcrew.atlassian.net/browse/KIN-49).

### Consequences

- The interim files (`assets/brand/kindling-mark-interim.*`) are removed.
- `assets/brand/kindling-icon-1024.png` is an opaque 1024×1024 master ready for native work.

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
- Superseded for icons by 2026-10-25 (KIN-48): the interim mark is retired.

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
| `flutter_launcher_icons` | deferred | Dev dependency; store icons → [KIN-49](https://informedcrew.atlassian.net/browse/KIN-49). Web icons → [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48) (`tool/brand_icons`). |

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
2. Multi-ticket PRs rebase-merge; single-ticket PRs squash-merge. Superseded 2026-11-03: Claude pull requests squash and Cursor pull requests rebase. Superseded 2026-11-13: every pull request squashes.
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
2. `.github/workflows/claude-review.yml` runs `anthropics/claude-code-action@v1` on `pull_request` opened / synchronize / reopened / ready_for_review (draft PRs are skipped). `@claude` mentions moved to `claude.yml` on 2026-11-01.
3. Auth is `claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}` only — a repo secret, never committed.
4. The model is pinned to `claude-sonnet-5-5` via `claude_args --model`.
5. The automatic review job only comments. It never approves, merges, pushes, or commits. Its prompt and `--disallowedTools` say so. What an `@claude` mention may do is the 2026-11-01 decision.
6. A push to the PR re-runs the review.

Ship order: open PR → automatic Claude Code review → resolve findings (re-review runs on push) → Phil's ship request → merge with CI green (Claude pull requests squash, Cursor pull requests rebase). Superseded 2026-11-13: every pull request squashes. → Jira Done → ROADMAP. **Never merge without Phil's ship request.**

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
