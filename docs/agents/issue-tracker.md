# Issue tracker: Jira (KIN)

Issues and specs for this repo live in the **KIN** project on Jira Cloud (`https://informedcrew.atlassian.net`). Use the Atlassian MCP v2 server for all operations. The project entry is `Atlassian-MCP-Server` in `.cursor/mcp.json` (`https://mcp.atlassian.com/v2/mcp`). Cursor may list that project server with a prefix. A user-level Atlassian MCP v2 server is the alternative when the session lists one; do not hardcode a user-specific prefix. Use whichever the session lists. There is no `gh issue` / GitHub Issues workflow here. Connection defaults: [`.cursor/rules/jira-kin.mdc`](../../.cursor/rules/jira-kin.mdc). Ticket body shape when filing: [kin-ship-loop](../../.cursor/skills/kin-ship-loop/SKILL.md) (§ Ticket description shape).

## Conventions

- Pass `cloudId: ebcd227d-1f6d-4a54-a6d7-cfe70e377a50` on every call. Scope JQL with `project = KIN`.
- **Read an issue**: `getJiraIssue` with the key (e.g. `KIN-16`). The default view is compact and has no comments. Pass `view: "evidence"` for the description and other decision-relevant fields. `getJiraIssue` reports a comment count and does not return the thread; call `listJiraIssueComments` for that. Rich text is markdown or html, not Atlassian Document Format.
- **List / search issues**: `searchJiraIssuesUsingJql`, e.g. `project = KIN AND status != Done ORDER BY rank`. Same default: compact view, no comments. Pass `fields` including `"comment"` when the search should include discussion (bodies are truncated) or `view: "evidence"` for decision-relevant fields. A ticket's full thread is `listJiraIssueComments`.
- **Comment on an issue**: `addOrEditJiraIssueComment` (markdown or html).
- **Change status**: `listJiraIssueTransitions`, then `transitionJiraIssue` with `transitionId` (for example `"21"` In Progress, `"41"` Done) or `transitionName`. Do not pass a nested transition object. Status changes follow the ship ritual in [`.cursor/skills/kin-ship-loop/SKILL.md`](../../.cursor/skills/kin-ship-loop/SKILL.md); do not invent other transitions.
- **Create an issue**: `createJiraIssue` in KIN only, and only after the user confirms the proposed issue (see the follow-up Jira gate in `kin-ship-loop`).
- **Link issues**: `createJiraIssueLink` (e.g. link type **Relates** from a follow-up to the shipped key).

## Finding the ticket for a branch or PR

Work references KIN keys rather than `#123` numbers:

- Squash-merged PR titles and commit subjects start with the key: `KIN-23: Bundle WEB Bible text as local JSON (#14)`.
- Feature branches carry the key: `feat/kin-<n>-…` (e.g. `feat/kin-23-web-bible-json`).
- PR bodies use `Closes KIN-N` when the PR completes the story.
- While a story is in flight, its SDD plan lives at `.cursor/plans/kin-<n>-….plan.md`. Read it alongside the Jira issue; the plan is deleted from `main` after Done.

Fetch the issue with `getJiraIssue` (`view: "evidence"` when the description matters) and treat its description plus acceptance criteria as the spec. Load the full comment thread with `listJiraIssueComments`. A JQL search that needs discussion passes `fields` including `"comment"` and still truncates bodies. Rich text is markdown or html, not Atlassian Document Format. Technical spec behind the stories: [`docs/technical_spec.md`](../technical_spec.md). Order of work: [`docs/ROADMAP.md`](../ROADMAP.md); longer path plans live under [`docs/plans/`](../plans/).

## When a skill says "publish to the issue tracker"

Propose the KIN issue (type, summary, description) to the user and wait for confirmation before calling `createJiraIssue`.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.
