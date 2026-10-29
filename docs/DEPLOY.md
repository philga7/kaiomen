# Deploying Kindling web previews

The Vercel project is the Kindling web app. GitHub Actions reads three repository secrets: `VERCEL_KINDLING_TOKEN`, `VERCEL_ORG_ID`, and `VERCEL_PROJECT_ID`. The values are stored in GitHub. They are not in this repo. Read `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` from the Vercel project settings.

## Git builds stay off

`vercel.json` sets `git.deploymentEnabled` to false. That only stops Git builds for commits that contain that file, so also disconnect the Git repository in the Vercel project settings.

The first deployment Vercel creates for a project is production, even from a Git build that was not asked to be production.

An early push of this branch, before `vercel.json` existed, created a production deployment of the repository tree. Its host `kindling-bice.vercel.app` is not the preview alias. Vercel Authentication is now set to all deployments, so that host redirects to login. Phil should delete deployment `dpl_3L9gr8TwJ7JtLnXpVcd6ztsv31km` (production) and `dpl_DjVzDRrPunDq8pQS1YvnMefQ1J2y` (preview). Do not delete every deployment before the next CLI deploy, or Vercel will treat that next deploy as the first one and make it production.

## What Actions deploys

GitHub Actions builds the web release and the Vercel CLI deploys the prebuilt `build/web` output. The commands are `vercel pull --environment=preview`, `vercel build`, and `vercel deploy --prebuilt`. The workflow does not deploy production. Same-repo pull requests and pushes to `main` each publish a preview. Forks are not deployed. On a pull request, the preview URL is one sticky comment.

## Stable alias

The stable alias is `https://kindling-preview.vercel.app`. Each preview deploy points that alias at the latest preview, and the workflow assigns it before the pull-request comment. `vercel alias` looks up a user account, and this team token does not have one, so the workflow calls the deployment alias API instead. The alias follows whichever preview finished last, not necessarily the pull request you have open.

The stable alias is behind Vercel Authentication again, the same as per-PR `*.vercel.app` URLs. A Deployment Protection Exception is not the current setup. All deployments stay behind Vercel Authentication.

## Automation bypass

The smoke command from KIN-87 reads the GitHub secret `VERCEL_AUTOMATION_BYPASS_SECRET` and sends it only as the `x-vercel-protection-bypass` header, with `x-vercel-set-bypass-cookie` so the rest of that browser context stays inside the wall. The secret is not in this repo, not in the query string, and not printed. When the secret or the preview URL is missing, `tool/smoke_web.sh` smokes the local `build/web` instead. It checks `version.json` `sha` before smoking a remote URL, and it does not assume the stable alias is this commit.

## Sign-in

Firebase Auth authorized domains and the Apple Services ID already include the stable alias (Phil, project `kindling-prod-7eded`). Per-PR URLs are guest-only because wildcards are not accepted, so Google and Apple sign-in need the stable alias.

## Before a public production deploy

Not done, and required before a public production deploy: HTTP referrer restrictions on the Firebase web API key for localhost, the stable alias, and the KIN-94 domain; the production domain on Firebase authorized domains and Apple; KIN-58 rules; KIN-67, KIN-68, and KIN-73 before the app is public.
