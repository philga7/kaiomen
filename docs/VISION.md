# Kaiomen vision

Kaiomen is a gamified Bible reading product for unchurched Gen Z. Two tracks:

1. **The Big Story** — 50 curated story units from Genesis to Revelation
2. **The Discipline** — daily chapter-by-chapter reading with streaks, XP, and Sabbath Mode

Tone: curious, not preachy. Every friction point between the user and the first session should be removed.

## Platform (current)

**Web-first.** The primary product is a responsive app that runs in mobile browsers (and desktop browsers), not a native App Store / Play launch.

- **Framework:** Flutter, targeting **Flutter web** — no rewrite. Nearly all of `lib/` carries over from the existing codebase.
- **Layout:** mobile-browser first (bottom nav on narrow viewports); side rail + centred max-width column on wide viewports.
- **Backend:** Firebase (Auth, Firestore, FCM / Web Push, Analytics, Remote Config).
- **Ship path:** Cloudflare hosts the web build, with a preview per pull request ([DECISIONS.md](DECISIONS.md), 2026-12-17). Production deploys from a tagged release when production deploy is turned on. The production host becomes `kaiomen.informedcrew.com`, and `kindling.informedcrew.com` redirects there at the cutover ([KIN-156](https://informedcrew.atlassian.net/browse/KIN-156)). The launch cut is guest-only and Hive-local, with the sample Big Story. Deny-all Firestore rules are already deployed. Every address stays behind Cloudflare Access until Phil says production is public. Previews stay behind that wall.
- **Native later:** iOS/Android store builds may return after the web product is real; store-shaped work is deprioritised as native-later (see [ROADMAP.md](ROADMAP.md), epic [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75)).

## Product invariants (unchanged)

- Hive-first UI; Firestore sync must not block the reading experience
- WEB Bible text bundled as local assets for MVP (no network fetch as source of truth)
- No leaderboards, hearts/lives, or social features in v1
- No notifications on the user’s Sabbath day (`settings.sabbath_day`)
- Firebase only behind service classes

## Decision log

Durable choices (web-first, Flutter web, etc.) live in [DECISIONS.md](DECISIONS.md). Item order lives in [ROADMAP.md](ROADMAP.md); Jira **KIN** is status source of truth.
