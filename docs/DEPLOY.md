# Deploying Kindling web previews

The Vercel project is the Kindling web app. GitHub Actions reads three repository secrets: `VERCEL_KINDLING_TOKEN`, `VERCEL_ORG_ID`, and `VERCEL_PROJECT_ID`. The values are stored in GitHub. They are not in this repo. Read `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` from the Vercel project settings.

## Git builds stay off

`vercel.json` sets `git.deploymentEnabled` to false. That only stops Git builds for commits that contain that file, so also disconnect the Git repository in the Vercel project settings.

The first deployment Vercel creates for a project is production, even from a Git build that was not asked to be production.

An early push of this branch, before `vercel.json` existed, created a production deployment of the repository tree. Its host `kindling-bice.vercel.app` is not the preview alias. Vercel Authentication is now set to all deployments, so that host redirects to login. Phil should delete deployment `dpl_3L9gr8TwJ7JtLnXpVcd6ztsv31km` (production) and `dpl_DjVzDRrPunDq8pQS1YvnMefQ1J2y` (preview). Do not delete every deployment before the next CLI deploy, or Vercel will treat that next deploy as the first one and make it production.

## What Actions deploys

GitHub Actions builds the web release and the Vercel CLI deploys the prebuilt `build/web` output. The commands are `vercel pull --environment=preview`, `vercel build`, and `vercel deploy --prebuilt`. The workflow does not deploy production. Same-repo pull requests and pushes to `main` each publish a preview. Forks are not deployed. On a pull request, the preview URL is one sticky comment.

## Stable alias

The stable alias is `https://kindling-preview.vercel.app`. Each preview deploy points that alias at the latest preview. The workflow assigns it through the Vercel API. `vercel alias` looks up a user account, and this team token does not have one. After the first deploy claims the alias, add a Deployment Protection Exception for that host (Project → Settings → Deployment Protection → Deployment Protection Exceptions). Per-PR `*.vercel.app` URLs stay protected behind Vercel Authentication.

Standard protection (all deployments except custom domains) leaves the production `*.vercel.app` host public. All deployments must stay behind Vercel Authentication until Phil adds the Deployment Protection Exception for `kindling-preview.vercel.app` only.

## Fallback

If that exception is removed later, Protection Bypass for Automation can send `x-vercel-protection-bypass`. This change does not create that secret. KIN-87 is the place that would use it.

## Sign-in

Firebase Auth authorized domains and the Apple Services ID already include the stable alias (Phil, project `kindling-prod-7eded`). Per-PR URLs are guest-only because wildcards are not accepted, so Google and Apple sign-in need the stable alias.

## Before a public production deploy

Not done, and required before a public production deploy: HTTP referrer restrictions on the Firebase web API key for localhost, the stable alias, and the KIN-94 domain; the production domain on Firebase authorized domains and Apple; KIN-58 rules; KIN-67, KIN-68, and KIN-73 before the app is public.
