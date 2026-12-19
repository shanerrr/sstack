# Tracker & Issue Reference

Load this file only when `build` receives a ticket, PR, or parent issue reference.

## Single ticket or PR

1. If the repo defines `docs/agents/issue-tracker.md` or `docs/agents/triage-labels.md`, read them and follow their configured tracker operations; otherwise use standard `gh` / MCP tracker tools.
2. Fetch the full issue (body, comments, labels, blockers). If the ticket is canceled or has an unresolved blocker, report the exact blocker and stop.
3. If the ticket names a parent spec, read only the parent sections relevant to this ticket (including any assigned migration or task table).
4. If the input is an existing pull request, check out its head branch and verify push access before editing; stop if it is a fork denying maintainer pushes.
5. When two criteria on the ticket directly contradict each other, ask the user which wins before coding and record the answer in a comment on the issue.

## Picking the next frontier ticket from a parent

When asked to pick the next ready child of a parent issue or spec:

1. List all child issues and resolve every declared blocker (do not assume missing blocker data means zero). Stop and report if listing is incomplete or a child is unreadable.
2. A **frontier** ticket is an open child of that exact parent, marked ready for agent work (per repo labels/status if configured), with all blockers verified complete (including external blockers).
3. Skip tickets whose acceptance criteria are already satisfied on the default branch or that wait purely on a human step (name them and why, then take the next).
4. Pick the eligible frontier ticket with the lowest numeric ID (breaking cross-team ties by full identifier). Announce the selected ticket before starting.
5. If no frontier ticket exists, report all blocked or remaining candidates and stop.

## Issue lifecycle

- Reference every implemented issue in slice commit messages (`#N`, `TEAM-123`, or local spec path).
- Keep issues **open** while on a feature branch; closing happens only after merge (e.g. via `ship-clean` or PR merge).
