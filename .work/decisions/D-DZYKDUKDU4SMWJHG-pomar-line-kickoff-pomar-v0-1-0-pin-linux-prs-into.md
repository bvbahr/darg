---
status: accepted
date: 2026-12-16
read_if:
  - you bump pomar or add a platform
  - you add or change a CI job, or wonder whether a change needs a pull request
  - you choose which model codes or reviews
  - you add or load vehicle tuning values
refs:
  - pomarlang:README.md
supersedes:
  - D-23IZ7YJAH4XQ4H5O
---

# D-DZYKDUKDU4SMWJHG pomar line kickoff: pomar v0.1.0 pin, Linux, PRs into pomar, herder roles, JSON tuning

## Context
The pomar line forks darg's main, whose kickoff record pins Goose and sets policy that holds for any language. The owner answered the pomar kickoff sheet (shelf pomar-kickoff, reviewed by astra) on 2026-12-16.

## Decision
- pomar is pinned to release v0.1.0, and bumped on purpose with the suite green.
- Milestone 1 builds and runs on Linux only; a browser build stays backlog.
- The remote is the public GitHub repo, as on the Goose line.
- Pull requests go into the branch pomar, checked by a pomar job of its own in GitHub Actions; a pull request whose checks fail does not merge.
- Roles come from agent-herder.local.toml, as on the Goose line.
- Vehicle tuning values that the export does not own live in validated JSON, loaded at start and on a vehicle reset, with a reload key.

## Why
Same policy as the Goose line, so the comparison measures the languages and not the process. pomar's README warns of breaking std changes before 1.0, so the pin makes upstream churn arrive on darg's schedule. Each line's CI runs only on its own code.

## Consequences
- A pomar bump is a change of its own, never folded into feature work.
- The Goose line's CI job does not run on this branch, and the pomar job does not run on main.
