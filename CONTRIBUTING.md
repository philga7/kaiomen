# Contributing to Kaiomen

Same process model as informed-news: **`main` + short-lived branches**, Conventional Commits, PR CI, and semantic-release on merge to `main`.

## Development setup

```bash
flutter pub get
flutter analyze
flutter test
```

CI pins Flutter **3.44.5** (stable); use the same locally. Architecture rules are in [AGENTS.md](AGENTS.md). Release tooling is Node-only and optional locally (`npm install` at the repo root, then `npm run release:dry-run`).

## Branch model

| Branch | Role |
|--------|------|
| **main** | Default branch. PRs merge here. CI's Semantic Release job runs semantic-release on push. |
| **feat/kin-*/…**, **fix/***, **docs/***, **chore/*** | Short-lived branches cut from `main`, merged via PR into `main`. |

There is **no** long-lived `develop` or staging branch.

## Conventional Commits

```
<type>(optional-scope): <subject>
```

| Type | Version impact |
|------|----------------|
| `feat` | Minor (`0.1.0` → `0.2.0`) |
| `fix` / `perf` | Patch |
| `BREAKING CHANGE` / `type!:` | Minor while on 0.x (see [Version line](#version-line-0x)) |
| `docs` / `chore` / `ci` / `test` / `style` / `build` / `refactor` | No release |

### Squash merges and semantic-release

semantic-release analyzes the **commit subject on `main`**. With squash merges, that subject is the **squash title** at merge time, not conventional lines nested in the body.

| Do | Don't |
|----|--------|
| Set the squash **title** to the bump you intend (`feat:…`, `fix:…`, `ci:…`) | Rely on nested `feat:` lines only in the squash body |
| Keep the squash **body** short; do **not** paste old `chore(release)` messages | Include GitHub's skip-ci token in the squash body (that suppresses CI and the release on `main`) |

Every pull request merges with `gh pr merge <n> --squash --delete-branch`. The squash title is the subject semantic-release reads, so set it to the bump you intend and name every KIN key on multi-ticket PRs. The branch still carries one Conventional Commit per ticket; squashing folds them into one commit on `main`. See [`.cursor/skills/kin-ship-loop/SKILL.md`](.cursor/skills/kin-ship-loop/SKILL.md) and the 2026-11-13 decision in [docs/DECISIONS.md](docs/DECISIONS.md).

Bot commits `chore(release): … [skip ci]` are intentional so CI and its release job do not loop on their own bump.

## Why both CI and Release?

- **CI** (`.github/workflows/ci.yml`, job **KIN analyze & test (Flutter)**): every PR into `main` and every push to `main` — `flutter pub get`, `flutter analyze --fatal-infos`, `flutter test`, then `flutter build web --release` with the release version, a stamped `version.json`, and a `web-build` artifact. A failed web build fails the job. That build is the run's only one: the preview job deploys it and Web smoke tests it. A pull request that changes only Markdown, `docs/` or `.cursor/` runs analyze and test and skips the build, preview, and smoke. No signing, no device or emulator, no Firebase calls. After it passes, the preview job deploys same-repo pull requests and pushes to `main` to Cloudflare with the `CLOUDFLARE_API_TOKEN` secret and the `CLOUDFLARE_ACCOUNT_ID` variable. See [docs/DEPLOY.md](docs/DEPLOY.md).
- **Release** (the **Semantic Release** and **Production deploy** jobs in `.github/workflows/ci.yml`): on a push to `main`, after the analyze job passes on that commit — `semantic-release`, then Deploy web when a tag was cut and `PRODUCTION_DEPLOY` is `true`.

Overlap on validation is intentional: a green PR does not skip the final gate before tagging. The push to `main` runs analyze and test once, and that same run tags (KIN-162).

Do not merge while CI is red, pending, or missing (`gh pr checks <n> --watch --fail-fast` must exit 0). `/kin-ship-loop` enforces this.

## Release ≠ deploy

| Concern | Where |
|---------|-------|
| **Source versioning** | semantic-release: `vX.Y.Z` tag, GitHub Release, `CHANGELOG.md`, root `package.json` / `package-lock.json` version |
| **Store version** | `pubspec.yaml` `version` (`name+build`). Set when a build goes to TestFlight / App Store / Play. semantic-release does not touch it, so the git tag and the store version are independent. |
| **App builds and store uploads** | Manual (signing, TestFlight, Play Console). The analyze job builds the web release once and uploads it as the run's `web-build` artifact for preview and Web smoke; it does not sign it or upload it to a store. Preview deploys are the separate preview job; see [docs/DEPLOY.md](docs/DEPLOY.md). |
| **Firebase** (`firebase.json`, rules, console config) | Deployed by hand with the Firebase CLI / console. Not triggered by the release job. |

`@semantic-release/npm` uses `npmPublish: false`; the root `package.json` exists only to pin release tooling. A release is a labelled point in history, not a rollout. When a store build ships, note the `vX.Y.Z` it was built from in the store release notes.

### Version line (0.x)

We stay on **`0.x`** until an intentional `1.0.0` decision. Baseline tag: **`v0.1.0`**. `.releaserc.json` maps breaking changes to a minor bump, so a `feat!:` goes `0.4.0` → `0.5.0`. To cut `1.0.0`, remove that `releaseRules` entry in the same PR as the breaking change.

## Required CI on `main` (operator steps)

**Off since 2026-12-27.** The ruleset "main requires CI" exists on GitHub and is disabled. While it was on, it refused the version commit that Semantic Release pushes to `main`, which blocked the release and the production deploy. Until it is back on, the merge gate is the ship-loop rule above. See the 2026-12-27 decision in [docs/DECISIONS.md](docs/DECISIONS.md).

To turn it back on, an admin runs these in order. The deploy key must exist first, or the next release can't push its commit:

1. **Release deploy key.** A ruleset blocks direct pushes, and on a personal-account repo the GitHub Actions app can't be a bypass actor, so the Release job pushes over SSH with a write deploy key. The Semantic Release job in `ci.yml` already passes `RELEASE_DEPLOY_KEY` to checkout; while the secret is unset it falls back to `GITHUB_TOKEN`.

   ```bash
   ssh-keygen -t ed25519 -N '' -C 'semantic-release deploy key' -f release_key
   gh repo deploy-key add release_key.pub --allow-write --title 'semantic-release (KIN-70)'
   gh secret set RELEASE_DEPLOY_KEY < release_key
   rm -P release_key release_key.pub
   ```

2. **Ruleset** requiring the CI job, with deploy keys as the only bypass (`15368` is the GitHub Actions app). One already exists (id `27249921`), so update it instead of adding a second. A `PUT` replaces the whole rule list, so this includes the rules it already had on 2026-12-27 (squash only, no deletion, no force-push). Compare with `gh api repos/philga7/kaiomen/rulesets/27249921` first, in case they changed:

   ```bash
   gh api -X PUT repos/philga7/kaiomen/rulesets/27249921 --input - <<'JSON'
   {"name":"main requires CI","target":"branch","enforcement":"active",
    "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
    "bypass_actors":[{"actor_id":null,"actor_type":"DeployKey","bypass_mode":"always"}],
    "rules":[{"type":"deletion"},{"type":"non_fast_forward"},
     {"type":"pull_request","parameters":{"allowed_merge_methods":["squash"],"dismiss_stale_reviews_on_push":true,
      "require_code_owner_review":false,"require_extra_approval_for_unattributed_changes":true,"require_last_push_approval":false,
      "required_approving_review_count":0,"required_review_thread_resolution":false,"required_reviewers":[]}},
     {"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":false,"do_not_enforce_on_create":false,
      "required_status_checks":[{"context":"KIN analyze & test (Flutter)","integration_id":15368}]}}]}
   JSON
   ```

3. **Verify:** `gh api repos/philga7/kaiomen/rulesets` lists it as `active`; a PR with a failing test can't merge; the next Semantic Release job pushes its `chore(release)` commit.

After that, land everything (including plan-file cleanups) through a PR. If the CI job is renamed, update the ruleset's required context in the same change, or every merge blocks on a check that never reports.

## Pull request process

1. Branch from `main`
2. Use Conventional Commits locally
3. `flutter analyze --fatal-infos` and `flutter test` pass
4. Open a PR into `main`; set the PR title to the intended conventional type (it usually becomes the squash title)
5. Reference Jira (`KIN-…`) and add `Closes KIN-…` when the PR completes the item
