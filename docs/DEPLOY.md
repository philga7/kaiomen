# Deploying Kaiomen web

Kaiomen web runs on Cloudflare as an assets-only Worker named `kaiomen-web` ([DECISIONS.md](DECISIONS.md), the two 2026-12-17 entries; [KIN-154](https://informedcrew.atlassian.net/browse/KIN-154), [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155)). It has no Worker script: every request is a free static-asset request. `wrangler.jsonc` at the repo root is its config. The `web/_headers` file sets response headers.

GitHub Actions builds `flutter build web --release` on the pinned Flutter and deploys `build/web` with a pinned Wrangler (`wrangler@4.173.1`). Workers Builds is not connected. GitHub Actions is the only deploy path.

## Secrets and variables

The values are stored in GitHub. They are not in this repo, and no workflow prints them.

| Name | Kind | Used by |
|------|------|---------|
| `CLOUDFLARE_API_TOKEN` | secret | Previews, preview cleanup, production deploy. Kaiomen's own token (`cloudflare-github-token-kaiomen`, Individual Workers Editor), separate from informed-news's. It has no zone permissions, so deploys must not change routes or Custom Domains |
| `CLOUDFLARE_ACCOUNT_ID` | variable | The same jobs |
| `CF_ACCESS_CLIENT_ID`, `CF_ACCESS_CLIENT_SECRET` | secrets | Cloudflare Access service token `kaiomen-ci-smoke`, for Web smoke and the production check |
| `PRODUCTION_DEPLOY` | variable | Holds production. Unset, so a tag does not go live |

Without the token or the account ID, a preview or deploy run says so in a notice and deploys nothing.

## Access before any address

Cloudflare Access protects the Worker itself ("All traffic"), so every address it answers on is behind sign-in: the `workers.dev` address, every Preview URL, and the Custom Domain `kaiomen.informedcrew.com`. The policy is "Cloudflare account". The reusable Service Auth policy "Kaiomen CI smoke" lets the `kaiomen-ci-smoke` service token through. It sits on the same Access application, never a second one. Do not use the account-wide "Protect all Workers": it would put informed-news's public `news.informedcrew.com` behind sign-in.

The order (Phil, 2026-12-17, on KIN-155):

1. Zero Trust on, the service token and the "Kaiomen CI smoke" policy (Phil).
2. The Worker exists with `workers_dev` and `preview_urls` off and no domain, so nothing answers. It was created on 2026-12-17 through the Cloudflare connector, with Phil's yes, as a one-page placeholder.
3. Phil protects the Worker behind Access and adds "Kaiomen CI smoke" to that application. The application is "kaiomen-web - Cloudflare Workers" (Zero Trust → Access controls → Applications).
4. Only then `workers_dev` and `preview_urls` go on, together. Done on 2026-12-18: the policies are "Kaiomen CI Smoke" and "Kaiomen Cloudflare account" (members of the Cloudflare account), and an anonymous request got the Access sign-in. `wrangler.jsonc` records both and a repo test keeps them equal. An anonymous request must get the Access sign-in, and a request with the service token must get the app.

If an anonymous request ever reaches the app, turn both off again and tell Phil.

## Previews

`.github/workflows/preview.yml` runs after the Flutter check in CI, for same-repo pull requests and pushes to `main`. It deploys the `web-build` artifact that the Flutter check built and stamped, so it installs no Flutter. Forks, Dependabot, and docs-only pull requests are not deployed; forks and Dependabot must not receive these secrets.

- A pull request gets the Preview `pr-<N>`: `https://pr-<N>-kaiomen-web.maestro7.workers.dev`. It follows every push to that pull request.
- A push to `main` gets the Preview `main`: `https://main-kaiomen-web.maestro7.workers.dev`. It replaces the old Vercel stable alias and follows the last push to `main`, not any pull request.
- The command is `wrangler preview --name <name>`. The job reads the Preview URL from Wrangler's output file and checks that it is that Preview's `workers.dev` address.
- On a pull request, the URL is one sticky comment.
- `.github/workflows/preview-cleanup.yml` deletes `pr-<N>` when the pull request closes. It shares the Preview job's concurrency group, so closing a pull request cancels a Preview run still in progress. Re-running CI on a closed pull request recreates `pr-<N>`; delete it from the Worker's Previews tab.

If a preview run has no URL (Preview URLs off, or a Wrangler error), it says so, and Web smoke smokes the local build instead.

## Production

`.github/workflows/deploy-web.yml` builds a tag and deploys it with `wrangler deploy`.

- CI's **Production deploy** job (`ci.yml`, on a push to `main`) calls it only when that run's semantic-release created a `v*` tag and `PRODUCTION_DEPLOY` is the string `true`. A pull request whose title starts with `ci` does not cut a tag.
- It checks out the tag, builds with `--build-name` from the tag and `--build-number=0`, and stamps `version.json` with that version, build number `0`, and the tagged commit's sha.
- It keeps the build as an artifact for 30 days.
- After the deploy it reads `version.json` from the production address with the service token, and fails unless the sha is the tag's commit.
- One deploy runs at a time, and a running deploy is never cancelled.

The production address is `https://kaiomen.informedcrew.com` ([KIN-156](https://informedcrew.atlassian.net/browse/KIN-156)). The Worker's `workers.dev` address answers too, behind the same Access wall.

## Production host (KIN-156)

`kaiomen.informedcrew.com` is a Worker Custom Domain on `kaiomen-web`. Cloudflare created its DNS record and certificate. It was added on 2026-12-18 through the Cloudflare connector with Phil's go-ahead. The dashboard equivalent is Workers & Pages → `kaiomen-web` → Settings → Domains & Routes → Add → Custom domain.

The Custom Domain lives on the Worker, not in `wrangler.jsonc`, which has no `routes`. When `routes` lists a Custom Domain, `wrangler deploy` writes the Worker's domain records on every deploy, even when nothing changed, and that needs Zone → Workers Routes → Edit on the token. With no `routes`, Wrangler skips that step and leaves the domain as it is. A repo test keeps `routes` out. To move or remove the host, change it on the Worker.

The Access application "kaiomen-web - Cloudflare Workers" targets the Worker itself (destination type `worker`), so it covers the Custom Domain like every other address. Check after any change to the domain: an anonymous request must get the Access sign-in.

`kindling.informedcrew.com` answers with a 301 to `https://kaiomen.informedcrew.com`, keeping the path and the query string. Its record in the `informedcrew.com` zone is a proxied placeholder (`AAAA` `100::`), and a single rule in Rules → Redirect Rules does the redirect:

- When: hostname equals `kindling.informedcrew.com`
- Then: dynamic URL `concat("https://kaiomen.informedcrew.com", http.request.uri.path)`, status 301, preserve query string

Readers who saved progress as a guest at the old address start fresh at the new one, because the browser keeps that data per address (DECISIONS 2026-12-12).

## Rollback

Run **Deploy web** by hand from `main` (it refuses any other branch) with the older tag (Actions → Deploy web → Run workflow, or `gh workflow run deploy-web.yml -f tag=vX.Y.Z`). That rebuilds the tag's app and deploys it, and the check confirms production serves it. `wrangler.jsonc` and `web/_headers` come from `main`, not from the tag, so a tag cut before KIN-155 still deploys with today's Worker settings. The tag still has to build with the pinned Flutter.

From a machine signed in to Cloudflare, `npx wrangler@4.173.1 rollback` in the repo root moves production to the previous version without a rebuild. It does not touch Previews.

## Headers

`web/_headers` sets these on every file:

- `Cache-Control: no-cache`, so browsers revalidate. That is what `vercel.json` did in practice: its immutable rule covered content-hashed file names, and Flutter's web output has none.
- informed-news's security headers: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Content-Security-Policy: frame-ancestors 'none'`, `Referrer-Policy: strict-origin-when-cross-origin`, and `Strict-Transport-Security: max-age=31536000` (no `includeSubDomains`, no preload).
- `X-Robots-Tag: noindex`, until Phil says production is public. Remove it then.

## Routing

`not_found_handling` is `single-page-application`: a page navigation to any path that is not a file gets `index.html` with a 200, and the app routes it.

- **Production** has no Worker script, so every missing path gets the app shell, including a missing file such as `/assets/nope.json`. Vercel returned 404 for paths with a dot.
- **Previews** run a no-op Worker script that `wrangler preview` adds. With a script, the fallback answers only navigation requests (`Sec-Fetch-Mode: navigate`, which browsers send), and other missing paths get a 404.

Web smoke fetches `/` and `/profile` as navigations. For `/assets/nope.json` it accepts a 404 or the shell, and fails anything that pretends to be the file.

## version.json

A preview reports the latest `v*` tag reachable from that commit, build number `0`, and that commit's sha. A tagged production build reports that tag, build number `0`, and the tagged commit's sha. `pubspec.yaml` stays `1.0.0+1` until a store process changes it. The file has `app_name`, `package_name`, `version`, `build_number`, and `sha`. It has no secrets.

## Web smoke

`tool/smoke_web.sh` smokes the run's own Preview. It sends `CF_ACCESS_CLIENT_ID` and `CF_ACCESS_CLIENT_SECRET` as the `CF-Access-Client-Id` and `CF-Access-Client-Secret` headers, only to the Preview's own origin, never in a URL, and never printed. When either secret or the Preview URL is missing, it smokes the local `build/web` instead. It checks `version.json` `sha` before smoking a remote URL, and it does not assume the `main` Preview is this commit.

Web smoke runs on `ubuntu-24.04`. Unpin that runner once Playwright supports Ubuntu 26.04. The analyze, preview, and release jobs stay on `ubuntu-latest`. Web smoke stays advisory until KIN-73.

## Sign-in

The launch cut is guest-only. Per-PR Preview URLs cannot sign in, because Firebase Auth authorized domains take no wildcards. `main-kaiomen-web.maestro7.workers.dev` is not on the Firebase authorized domains. Adding it is optional, and only matters once sign-in returns (KIN-24). `kaiomen.informedcrew.com` is on the Firebase Auth authorized domains of `kindling-prod-7eded` (KIN-156). `kindling.informedcrew.com` stays there until the 301 is verified, then Phil may remove it. The Apple Services ID for the production host still belongs to KIN-24.

## Before a public production deploy

Done:

- KIN-58 deny-all Firestore rules, deployed to `kindling-prod-7eded` on 2026-11-19. Per-user rules are KIN-18, before any client write.
- The HTTP referrer restriction on the Firebase web API key, including localhost and `https://kindling.informedcrew.com/*` (KIN-94).
- The cutover to `kaiomen.informedcrew.com` (KIN-156, Phil's steps, done before its pull request merged): the Custom Domain, the 301 from `kindling.informedcrew.com`, `kaiomen.informedcrew.com` on the Firebase Auth authorized domains, and `https://kaiomen.informedcrew.com/*` on the web API key's HTTP-referrer allow-list (KIN-94). The old host stays on both lists until the 301 is verified.
- KIN-103, KIN-137, and KIN-141 are done.

Still required before go-live: Phil sets `PRODUCTION_DEPLOY` to `true`, after the KIN-156 steps above are done.

Still required before the host is public: Phil says production may leave Cloudflare Access. Until that separate yes, every address stays behind Access. Previews stay behind Access after that too.

KIN-67 is optional Hive hardening before the app is public. KIN-68 is done. KIN-73 stays the process merge gate; the `main` ruleset exists but is off (see [CONTRIBUTING.md](../CONTRIBUTING.md)).

## Retiring Vercel (KIN-156)

`kindling.informedcrew.com` no longer points at Vercel: it redirects (see "Production host"). Once the 301 is verified, Phil retires the Vercel project (still named `kindling`) and deletes the `VERCEL_KINDLING_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID`, and `VERCEL_AUTOMATION_BYPASS_SECRET` secrets. No workflow reads them after KIN-155.
