# Deploying Kaiomen web

## Moving to Cloudflare (decided, pending)

Kaiomen web is moving from Vercel to Cloudflare, with the production host `kaiomen.informedcrew.com` and a 301 from `kindling.informedcrew.com` ([DECISIONS.md](DECISIONS.md), 2026-12-17; [KIN-154](https://informedcrew.atlassian.net/browse/KIN-154)). Nothing has moved yet. [KIN-155](https://informedcrew.atlassian.net/browse/KIN-155) sets up Cloudflare hosting for production and previews and rewrites this file. [KIN-156](https://informedcrew.atlassian.net/browse/KIN-156) cuts production over to the new host. Until KIN-155 lands, everything below describes the Vercel setup that runs today.

The Vercel project is the Kaiomen web app. It is still named `kindling` and is retired after the Cloudflare cutover ([KIN-156](https://informedcrew.atlassian.net/browse/KIN-156)). GitHub Actions reads three repository secrets: `VERCEL_KINDLING_TOKEN`, `VERCEL_ORG_ID`, and `VERCEL_PROJECT_ID`. The values are stored in GitHub. They are not in this repo. Read `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` from the Vercel project settings.

## Git builds stay off

`vercel.json` sets `git.deploymentEnabled` to false. That only stops Git builds for commits that contain that file, so also disconnect the Git repository in the Vercel project settings.

The first deployment Vercel creates for a project is production, even from a Git build that was not asked to be production.

An early push of this branch, before `vercel.json` existed, created a production deployment of the repository tree. Its host `kindling-bice.vercel.app` is not the preview alias. Vercel Authentication is now set to all deployments, so that host redirects to login. Phil should delete deployment `dpl_3L9gr8TwJ7JtLnXpVcd6ztsv31km` (production) and `dpl_DjVzDRrPunDq8pQS1YvnMefQ1J2y` (preview). Do not delete every deployment before the next CLI deploy, or Vercel will treat that next deploy as the first one and make it production.

## What Actions deploys

GitHub Actions builds the web release and the Vercel CLI deploys the prebuilt `build/web` output.

Same-repo pull requests and pushes to `main` each publish a preview. The preview commands are `vercel pull --environment=preview`, `vercel build`, and `vercel deploy --prebuilt`. Forks are not deployed. On a pull request, the preview URL is one sticky comment.

Production is a different job, in `.github/workflows/release.yml`. It runs only when that semantic-release run created a `v*` tag and the repository variable `PRODUCTION_DEPLOY` is the string `true`. The variable is unset, so a tag does not go live. A pull request whose title starts with `ci` does not cut a tag. The production commands are `vercel pull --environment=production`, `vercel build`, and `vercel deploy --prebuilt`. The job checks out the new tag, builds with `--build-name` from that tag and `--build-number=0`, and stamps `version.json` with that version, build number `0`, and the tagged commit's sha.

## Stable alias

The stable alias is `https://kindling-preview.vercel.app`. Each preview deploy points that alias at the latest preview, and the workflow assigns it before the pull-request comment. `vercel alias` looks up a user account, and this team token does not have one, so the workflow calls the deployment alias API instead. The alias follows whichever preview finished last, not necessarily the pull request you have open.

The stable alias is behind Vercel Authentication again, the same as per-PR `*.vercel.app` URLs. A Deployment Protection Exception is not the current setup. All deployments stay behind Vercel Authentication.

## Production host

The production host is `https://kindling.informedcrew.com`. It is the production domain on the `kindling` Vercel project. It is separate from `https://kindling-preview.vercel.app`. The production job does not assign the preview alias, and the preview job does not assign the production host.

`git.deploymentEnabled` stays false. The domain, DNS, and certificate are already on the project, so this job is not a first deployment of a new project. The first-deployment warning above still applies if every deployment is deleted.

## version.json

A preview reports the latest `v*` tag reachable from that commit (`0.12.0` today), build number `0`, and that commit's sha. A tagged production build reports that tag, build number `0`, and the tagged commit's sha. `pubspec.yaml` stays `1.0.0+1` until a store process changes it. The file has `app_name`, `package_name`, `version`, `build_number`, and `sha`. It has no secrets.

## Rollback

To revert a bad production deploy, roll production back to the previous production deployment. In the Vercel dashboard that is Instant Rollback. From a machine that already has the Vercel token in its environment:

```bash
vercel rollback
```

That moves `kindling.informedcrew.com` to the previous production deployment. It does not retarget `kindling-preview.vercel.app`. Do not delete every deployment as a way to roll back.

## Automation bypass

The smoke command from KIN-87 reads the GitHub secret `VERCEL_AUTOMATION_BYPASS_SECRET` and sends it only as the `x-vercel-protection-bypass` header, with `x-vercel-set-bypass-cookie` so the rest of that browser context stays inside the wall. The secret is not in this repo, not in the query string, and not printed. When the secret or the preview URL is missing, `tool/smoke_web.sh` smokes the local `build/web` instead. It checks `version.json` `sha` before smoking a remote URL, and it does not assume the stable alias is this commit.

Web smoke runs on `ubuntu-24.04`. Unpin that runner once Playwright supports Ubuntu 26.04. The analyze, preview, and release jobs stay on `ubuntu-latest`.

## Sign-in

Firebase Auth authorized domains and the Apple Services ID already include the stable alias (Phil, project `kindling-prod-7eded`). `kindling.informedcrew.com` is on the Firebase authorized domains. The Apple Services ID for that host is still open and belongs to KIN-24, not to this guest-only cut. Per-PR URLs are guest-only because wildcards are not accepted, so Google and Apple sign-in need the stable alias.

## Before a public production deploy

Done:

- KIN-58 deny-all Firestore rules, deployed to `kindling-prod-7eded` on 2026-11-19. Per-user rules are KIN-18, before any client write.
- The HTTP referrer restriction on the Firebase web API key, including localhost, the stable alias, and `https://kindling.informedcrew.com/*` (KIN-94).
- The production domain on Firebase authorized domains.

KIN-103 and KIN-137 are merged, and KIN-141 (hide the stubbed Apple and Google buttons) is done. Still required before go-live: the Cloudflare move (KIN-155, then KIN-156), then Phil sets `PRODUCTION_DEPLOY` to `true`.

Still required before the host is public: Phil says the production host may leave Vercel Authentication. Until that separate yes, all deployments stay behind the wall, including `kindling.informedcrew.com`. The preview alias stays behind the wall after that too.

KIN-67 is optional Hive hardening before the app is public. KIN-68 is done. KIN-73 stays the process merge gate; there is still no GitHub Pro ruleset.
