---
status: accepted
date: 2026-12-16
read_if:
  - you bump Goose or its packages
  - you add a platform, publish, or pick a licence
  - you choose which model codes or reviews
  - you add or load vehicle tuning values
refs:
---

# D-23IZ7YJAH4XQ4H5O Kickoff defaults: Goose pin, Linux, private gitea, herder roles, JSON tuning

## Context
At kickoff the owner accepted the lead's defaults, apart from the assets one, which a separate decision overturns.

## Decision
- Goose is pinned to one compiler revision with its matching package revisions (physics, gfx), and bumped on purpose with the suite green.
- Milestone 1 builds and runs on Linux.
- The remote is a private repo on the local gitea. The licence is decided before anything is published.
- Roles come from agent-herder.local.toml: Sonnet subagents code, Opus plans and does graphical work, and every review runs on the reviewer role (GPT 6.3 astra), never on Opus.
- Vehicle tuning values that the export does not own live in validated JSON, loaded at start and on a vehicle reset, with a reload key.

## Why
Goose changes daily, so a pin makes upstream churn arrive on darg's schedule. Each other default is the cheapest choice that keeps milestone 1 on vehicles. The owner set the reviewer role.

## Consequences
- A Goose bump is a change of its own, never folded into feature work.
- Nothing platform-specific is built for Windows or macOS in milestone 1 (B-VN3NRNMD6OFT6CKY).
- Publishing waits on a licence choice (B-4WMYI3X7UASWV2CZ).
- When agent-herder.local.toml changes, the roles follow it; this record does not restate it.
