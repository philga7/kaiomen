# Issue tracker: Jira (KIN)

Issues and specs for this repo live in the **KIN** project on Jira Cloud (`https://informedcrew.atlassian.net`). Use the Atlassian MCP server for all operations (`user-Atlassian-MCP-Server` or `project-0-kindling-Atlassian-MCP-Server`, whichever the session lists); there is no `gh issue` / GitHub Issues workflow here. Connection defaults: [`.cursor/rules/jira-kin.mdc`](../../.cursor/rules/jira-kin.mdc). Ticket body shape when filing: [kin-ship-loop](../../.cursor/skills/kin-ship-loop/SKILL.md) (§ Ticket description shape).

## Conventions

- Pass `cloudId: ebcd227d-1f6d-4a54-a6d7-cfe70e377a50` on every call. Scope JQL with `project = KIN`.
- **Read an issue**: `getJiraIssue` with the key (e.g. `KIN-16`).
- **List / search issues**: `searchJiraIssuesUsingJql`, e.g. `project = KIN AND status != Done ORDER BY rank`.
- **Comment on an issue**: `addCommentToJiraIssue`.
- **Change status**: `getTransitionsForJiraIssue`, then `transitionJiraIssue`. Status changes follow the ship ritual in [`.cursor/skills/kin-ship-loop/SKILL.md`](../../.cursor/skills/kin-ship-loop/SKILL.md); do not invent other transitions.
- **Create an issue**: `createJiraIssue` in KIN only, and only after the user confirms the proposed issue (see the follow-up Jira gate in `kin-ship-loop`).
- **Link issues**: `createIssueLink` (e.g. **Relates** from a follow-up to the shipped key).

## Finding the ticket for a branch or PR

Work references KIN keys rather than `#123` numbers:

- Squash-merged PR titles and commit subjects start with the key: `KIN-23: Bundle WEB Bible text as local JSON (#14)`.
- Feature branches carry the key: `feat/kin-<n>-…` (e.g. `feat/kin-23-web-bible-json`).
- PR bodies use `Closes KIN-N` when the PR completes the story.
- While a story is in flight, its SDD plan lives at `.cursor/plans/kin-<n>-….plan.md`. Read it alongside the Jira issue; the plan is deleted from `main` after Done.

Fetch the issue with `getJiraIssue` and treat its description (plus acceptance criteria and comments) as the spec. Technical spec behind the stories: [`docs/technical_spec.md`](../technical_spec.md). Order of work: [`docs/ROADMAP.md`](../ROADMAP.md); longer path plans live under [`docs/plans/`](../plans/).

## When a skill says "publish to the issue tracker"

Propose the KIN issue (type, summary, description) to the user and wait for confirmation before calling `createJiraIssue`.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.
