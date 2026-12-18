---
name: agent-browser
description: Kaiomen's browser smoke for the Flutter web app. Use when smoking boot, onboarding, a chapter, or a preview URL. The upstream agent-browser CLI stub is superseded by tool/smoke_web.sh.
---

# Kaiomen web smoke

The upstream agent-browser CLI stub is superseded. Kaiomen's harness is one Playwright command.

```bash
tool/smoke_web.sh
tool/smoke_web.sh https://pr-123-kaiomen-web.maestro7.workers.dev
```

With no URL, the command serves `build/web` on its own port (and builds it when `main.dart.js` is missing). A remote URL is behind Cloudflare Access and is smoked only when `CF_ACCESS_CLIENT_ID` and `CF_ACCESS_CLIENT_SECRET` (the CI service token) are both set. They are sent as the `CF-Access-Client-Id` and `CF-Access-Client-Secret` headers, only to the preview's own origin. They are never put in the query string, the repo, or the logs.

Before a remote run, the command reads `/version.json` and refuses to continue when `sha` is not this commit. Use the pull request's own Preview (`pr-<N>`), not the `main` Preview: `main` follows the last push to `main`, not your branch.

Each pass starts from a new browser context with empty storage. The command runs that pass twice on Chromium. WebKit is best-effort. Semantics are turned on only inside the smoke, by clicking `flt-semantics-placeholder`. The script does not sign in and fails if it sees an Auth sign-in or a Firestore write.

Screenshots and response headers land in `tool/smoke/artifacts`. There is no HAR and no Playwright trace.

CI runs the same command after the preview deploy. That job is advisory until KIN-73. When `CF_ACCESS_CLIENT_ID`, `CF_ACCESS_CLIENT_SECRET` or the preview URL is missing, CI smokes the local build instead.
