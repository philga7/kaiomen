# KIN-104 — production deploy from the tagged release

## Tasks

1. Detect the one new `v*` tag this semantic-release run created (`tool/new_release_tag.sh`).
2. Add a production job in `.github/workflows/release.yml` that runs only when that tag exists and the repository variable `PRODUCTION_DEPLOY` is `true`.
3. Check out that tag, build with `--build-name` and `--build-number=0`, stamp `version.json`, and `vercel deploy --prebuilt --environment=production`.
4. Pin the job in `test/repo/production_workflow_test.dart`. Leave `preview.yml` and `ci.yml` preview-only.

## Ruling

The tasks share one workflow and one hold variable, so they ship as one commit. A subagent per task would split that commit.

`PRODUCTION_DEPLOY` stays unset. The pull request title stays `ci(...)`, so the squash merge does not cut a tag.
