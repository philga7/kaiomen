---
name: agent-browser
description: Kindling's browser smoke for the Flutter web app. Use when smoking boot, onboarding, a chapter, or a preview URL. The upstream agent-browser CLI stub is superseded by tool/smoke_web.sh.
---

# Kindling web smoke

The upstream agent-browser CLI stub is superseded. Kindling's harness is one Playwright command.

```bash
tool/smoke_web.sh
tool/smoke_web.sh https://your-preview.vercel.app
```

With no URL, the command serves `build/web` on its own port (and builds it when `main.dart.js` is missing). A remote URL is smoked only when `VERCEL_AUTOMATION_BYPASS_SECRET` is set. The secret is sent as the `x-vercel-protection-bypass` header plus `x-vercel-set-bypass-cookie`. It is never put in the query string, the repo, or the logs.

Before a remote run, the command reads `/version.json` and refuses to continue when `sha` is not this commit. Do not point it at `https://kindling-preview.vercel.app` and assume that alias is this PR. The alias follows whichever preview finished last.

Each pass starts from a new browser context with empty storage. The command runs that pass twice on Chromium. WebKit is best-effort. Semantics are turned on only inside the smoke, by clicking `flt-semantics-placeholder`. The script does not sign in and fails if it sees an Auth sign-in or a Firestore write.

Screenshots and response headers land in `tool/smoke/artifacts`. There is no HAR and no Playwright trace.

CI runs the same command after the preview deploy. That job is advisory until KIN-73. When the bypass secret or the preview URL is missing, CI smokes the local build instead.
