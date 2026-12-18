# KIN-155 — serve Kaiomen web from Cloudflare (production and per-PR previews)

Approach: `/subagent-driven-development` (ticket's Approach line). Builder: Claude, under Phil's 2026-12-16 override for `.github/**`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/VISION.md` and `docs/DEPLOY.md`.
PR title: `ci(KIN-155): serve Kaiomen web from Cloudflare` (a `ci` title cuts no tag, so the merge does not start a production deploy).

## Decided (Phil, 2026-12-17)

- First deploy: option A. The connector created `kaiomen-web` (placeholder, `workers_dev` and `preview_urls` off, no domain); checked unreachable from outside.
- Keep the Worker: assets-only static requests are free.
- Build with the plan's defaults for the Worker name, the production address until KIN-156, and the shared token. Security headers: informed-news's set plus `X-Robots-Tag: noindex` (Phil, 2026-12-18).
- Found while building: Cloudflare's assets-only SPA mode answers a missing file with the shell (200 HTML); Vercel answered 404 for paths with a dot. Web smoke accepts either. Turning previews on needs one more connector call (`workers_dev` / `preview_urls` only change on `wrangler deploy`, and production stays held).

- 2026-12-18: Access application has "Kaiomen CI Smoke" and "Kaiomen Cloudflare account" (added through the connector with Phil's yes); `workers_dev` and `preview_urls` on; anonymous requests get 302 to the Access login; Web smoke green against `pr-88`. Previews run a no-op Worker script, so smoke fetches pages as navigations, through `node:http(s)`.

## Questions for Phil (before building)

1. **Worker name: `kaiomen-web`.** URLs: production `kaiomen-web.maestro7.workers.dev` until KIN-156 adds `kaiomen.informedcrew.com`; per-PR previews `pr-<N>-kaiomen-web.maestro7.workers.dev`; the `main` preview `main-kaiomen-web.maestro7.workers.dev` (replaces `kindling-preview.vercel.app` as the stable preview).
2. **Security headers.** `vercel.json` has none today. Proposed, from informed-news's `_headers`: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Content-Security-Policy: frame-ancestors 'none'`, `Referrer-Policy: strict-origin-when-cross-origin`, `Strict-Transport-Security: max-age=31536000` (no `includeSubDomains`, no preload). Optional extra: `X-Robots-Tag: noindex` until production is public (Cloudflare already adds it on `workers.dev` previews). None of these block Firebase Auth's popup or redirect, which frame `firebaseapp.com`, not us. A full script CSP is out of scope. Yes / no / change?
3. **How the first deploy happens.** No workflow can create the Worker before this PR merges, and Claude never handles the token. Options:
   - **A (recommended):** Phil allows one write through the Cloudflare connector: create `kaiomen-web` as an assets-only Worker with a one-page placeholder, `workers_dev` off, `preview_urls` off, no route or domain. Nothing is reachable. Then step 3d.
   - **B:** Phil runs `npx wrangler@4.173.1 deploy` once from this branch (after `flutter build web --release`), signed in as himself.
   - **C:** the PR's preview job deploys once when the Worker is missing. Not recommended: it puts a production deploy path in a PR job.
4. **Production host until KIN-156:** the production job deploys to `kaiomen-web` and checks `kaiomen-web.maestro7.workers.dev/version.json`. `kindling.informedcrew.com` stays on Vercel (its last production deploy) until KIN-156 moves it. `PRODUCTION_DEPLOY` stays unset, so nothing goes live from this PR either way. OK?
5. **Token:** reuse `CLOUDFLARE_API_TOKEN` (account + informedcrew.com zone) as already set up; no new token. Wrangler, not `cf`: pinned `wrangler@4.173.1` (the version informed-news runs; `wrangler preview` needs 4.135+). `cf` would work for plain files, but one pinned tool across both apps is simpler to maintain and to roll back.

## Rollout (the Access order from Phil's 2026-12-17 comment)

- **3a (Phil, done):** Zero Trust on; service token `kaiomen-ci-smoke` in `CF_ACCESS_CLIENT_ID` / `CF_ACCESS_CLIENT_SECRET`; reusable Service Auth policy "Kaiomen CI smoke".
- **3b (first deploy):** Worker `kaiomen-web` exists, `workers_dev: false`, `preview_urls: false`, no custom domain. Builder stops and asks Phil.
- **3c-3d (Phil):** Worker → Access → Protect this Worker behind Access → All traffic, policy "Cloudflare account"; then add "Kaiomen CI smoke" to that same application in Zero Trust. Never "Protect all Workers" (would wall `news.informedcrew.com`).
- **3e (builder):** turn on `workers_dev: true` and `preview_urls: true` in `wrangler.jsonc`, push; check (1) an anonymous `curl` to the `workers.dev` host and to a preview URL gets the Access login (302 to `*.cloudflareaccess.com` or 403), never the app; (2) the Web smoke job, which sends the service token, passes against the preview. Results go in the PR body.

Both flags stayed `false` until 3e was verified; they went on together on 2026-12-18.

## Tasks (failing repo test first in each)

1. **Wrangler config + headers.** `wrangler.jsonc` at the repo root: `name: kaiomen-web`, `compatibility_date`, `assets.directory: ./build/web`, `assets.not_found_handling: single-page-application`, no `main`, `workers_dev` / `preview_urls` as above, no `routes`. `web/_headers` (Flutter copies `web/` into `build/web`): `/*` `Cache-Control: no-cache` plus the agreed security headers. Today's Flutter output has no content-hashed file names, so Vercel's `immutable` rule matched nothing; the plan keeps that behavior and the test pins it. Remove `vercel.json`. Rewrite `vercel_config_test` as `cloudflare_config_test`.
2. **Previews (`preview.yml`).** Keep build + `web_release_version.sh` + `write_web_build_sha.sh` + `web-build` artifact. Replace the Vercel steps with `npx wrangler@4.173.1 preview --name <pr-N | main>`, reading the URL from `WRANGLER_OUTPUT_FILE_PATH` (not `--json`) (`CLOUDFLARE_API_TOKEN` secret, `vars.CLOUDFLARE_ACCOUNT_ID`, `WRANGLER_SEND_METRICS=false`), parse the Preview URL, require `^https://[a-z0-9-]+-kaiomen-web\.maestro7\.workers\.dev$`. No token → notice, no deploy, no failure. Sticky comment: same `<!-- kindling-preview -->` marker, says the URL is behind Cloudflare Access and guest-only. Drop the alias step (the `main` preview is the stable one). Add a `closed` cleanup: `wrangler preview delete --name pr-N --skip-confirmation` (new small workflow on `pull_request: closed`, same-repo only). Fork and Dependabot rules unchanged. `ci.yml` passes the new secrets. Rewrite `preview_workflow_test`.
3. **Production (`release.yml` + new `deploy-web.yml`).** `deploy-web.yml`: `workflow_call` (tag input) from the production job and `workflow_dispatch` (tag input) for redeploy/rollback; `concurrency: deploy-web`, no cancel; runs only from `main`; no GitHub `environment:` (needs a paid plan on a private repo); check tag format; check out the tag; build with `--build-name` from the tag and `--build-number=0`; stamp `version.json`; keep the build as an artifact; `wrangler deploy --tag vX.Y.Z --message ...`; no token → notice and no deploy. Served-host check: fetch `https://kaiomen-web.maestro7.workers.dev/version.json` with the Access service token, retry up to ~60 s, require `sha` = the tag's commit. The release production job keeps `needs.release.outputs.released == 'true' && vars.PRODUCTION_DEPLOY == 'true'`. Rewrite `production_workflow_test`.
4. **Smoke through Access.** `tool/smoke/smoke.mjs` and `fetch.mjs`: replace the Vercel bypass with `CF-Access-Client-Id` / `CF-Access-Client-Secret`, sent only to the preview's own origin (Playwright `context.route` adds them to same-origin requests only, so gstatic canvaskit and font requests stay clean), never in a URL, never printed. `smoke_web.sh` falls back to the local build when either secret is missing. The `version.json` sha check stays first. Rewrite `fetch.test.mjs`, `smoke_command_test`.
5. **Docs and the rest.** `docs/DEPLOY.md` rewritten for Cloudflare: secrets and variables (names only), previews, production, rollback (run Deploy web with an older tag, or `wrangler rollback`), Access and the smoke token, the 3a-3e order, what Phil retires in KIN-156 (Vercel project and `VERCEL_*` secrets). `CLAUDE.md` bypass-secret line, `.github/workflows/claude.yml`, `docs/technical_spec.md`, `docs/AGENT_SKILLS.md`, the `agent-browser` skill. `DECISIONS.md`: a short KIN-155 entry (Worker name, previews naming, headers decision, first-deploy route). `VISION.md` / `ROADMAP.md` row 11. Rewrite `hosting_docs_test`, `deploy_doc_test`, `claude_builder_job_test`, `claude_builder_rules_test`, `firebase_config_test`, `web_shell_test` where they pin Vercel names. `docs/WHATS_NEW.md`: **No user-visible change.**

Tasks 2-4 share the CI secret wiring, so they land in one commit with 1 and 5 (one commit per ticket).

## Not in this PR

- Hostnames, DNS, the 301, Firebase authorized domains: KIN-156.
- Firebase writes: none. Secrets: names only.
- KIN-128 / KIN-131 (smoke workflow) follow this ticket. Web smoke stays advisory (KIN-73) and on `ubuntu-24.04`.
- Workers Builds stays disconnected.

## Phil after merge (DEPLOY.md lists these)

- Add `main-kaiomen-web.maestro7.workers.dev` to Firebase authorized domains only if sign-in is wanted on the stable preview (guest-only today; optional).
- Leave the Vercel project in place until KIN-156 verifies the cutover.

## Risks

- A push that edits `.github/workflows` may be refused for token scope: report it, don't work around it.
- The Preview URL comes from Wrangler's output file (`type: "preview"`, `preview_urls`), and the job checks it against the pinned `pr-<N>-kaiomen-web.maestro7.workers.dev` shape; an unexpected shape is a notice and Web smoke falls back to the local build.
- Access on previews: if the anonymous check in 3e ever returns the app, stop, turn `preview_urls` back off, and tell Phil.
