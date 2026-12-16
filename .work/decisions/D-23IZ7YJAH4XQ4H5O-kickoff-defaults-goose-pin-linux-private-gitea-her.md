---
status: accepted
date: 2026-12-16
read_if:
  - you bump Goose or its packages
  - you add a platform or pick a licence
  - you add or change a CI job, or wonder whether a change needs a pull request
  - you choose which model codes or reviews
  - you add or load vehicle tuning values
refs:
---

# D-23IZ7YJAH4XQ4H5O Kickoff defaults: Goose pin, Linux, public GitHub with CI on pull requests, herder roles, JSON tuning

## Context
At kickoff the owner accepted the lead's defaults, apart from the assets one, which a separate decision overturns.

## Decision
- Goose is pinned to one compiler revision with its matching package revisions (physics, gfx), and bumped on purpose with the suite green.
- Milestone 1 builds and runs on Linux.
- The remote is the public GitHub repo, the owner's choice once its origin turned out to be set up there.
- GitHub Actions checks every pull request; a push to main is not gated. Each job arrives with the code it checks.
- Roles come from agent-herder.local.toml: Sonnet subagents code, Opus plans and does graphical work, and every review runs on the reviewer role (GPT 6.3 astra), never on Opus.
- Vehicle tuning values that the export does not own live in validated JSON, loaded at start and on a vehicle reset, with a reload key.

## Why
Goose changes daily, so a pin makes upstream churn arrive on darg's schedule. Each other default is the cheapest choice that keeps milestone 1 on vehicles. The owner set the reviewer role.

## Consequences
- A Goose bump is a change of its own, never folded into feature work.
- Nothing platform-specific is built for Windows or macOS in milestone 1 (B-VN3NRNMD6OFT6CKY).
- The repo is public before a licence is chosen, so choosing one is near-term work.
- A pull request whose checks fail does not merge, so a change that needs CI's verdict goes through a pull request.
- When agent-herder.local.toml changes, the roles follow it; this record does not restate it.
