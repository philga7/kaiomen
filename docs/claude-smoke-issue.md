# Claude builder smoke issue

Phil pastes the body below into a new GitHub issue after this workflow is on `main`. Do not open it from the setup pull request. After the smoke, close that issue and its pull request.

Pass means exactly one Claude Actions run with `event=issues`, tests ran, the pull request author is `claude[bot]`, and merge stays blocked until Phil approves. Each gap becomes its own proposed ticket.

## Issue body

```
@claude

KIN key: KIN-117.

In docs/WHATS_NEW.md, the header line that starts with "Each `/kin-ship-loop` pull request" does not link the skill. On that one line, link `/kin-ship-loop` to `../.cursor/skills/kin-ship-loop/SKILL.md`. Do not change any other line.

Failing-test-first is waived. This is a docs-only one-line fix.

Run `flutter analyze --fatal-infos` and `flutter test`. Paste the pass/fail summary in the pull request body.

Open the pull request yourself with `gh pr create`. The title is a Conventional Commit with the KIN key. The body says `Closes #<issue>` using this issue's number, and **No user-visible change.**

Do not merge.
```
