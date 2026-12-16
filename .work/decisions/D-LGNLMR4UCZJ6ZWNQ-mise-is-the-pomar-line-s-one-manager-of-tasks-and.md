---
status: accepted
date: 2026-12-16
read_if:
  - you add a task, a tool or a pin to the pomar line
  - you change how pomar or reuse is installed
refs:
  - mise.toml
  - mise.lock
---

# D-LGNLMR4UCZJ6ZWNQ mise is the pomar line's one manager of tasks and tools, and pomar comes by checksum

## Context
The Goose and C3 lines run their tasks and fetch their tools through mise; the pomar line ran its own scripts under tools/ and fetched pomar by hand against toolchain/pomar.pin (2026-12-16, the owner).

## Decision
- Every task people, hooks or CI run is a mise file task in mise-tasks/, and every tool (pomar through the github backend, reuse through pipx with its charset-normalizer extra, uv, python) is pinned in mise.toml with its checksum in mise.lock.
- CI and the README install with `mise install --locked`, which fails on a tool the lock cannot vouch for; the lock's linux-x64 pomar checksum is the digest the old pin held.
- The pin policy of D-DZYKDUKDU4SMWJHG stands: pinned, bumped on purpose with the suite green. It is not superseded.

## Why
One way to set up and run on all three lines, so a lane reads setup once and every tool arrives at a version and a checksum that are committed, not whatever a download was. `lockfile = true` alone records what it downloads; only --locked refuses.

## Consequences
A pin bump is an edit to mise.toml plus `mise lock`, reviewed with its checksums; a tool outside mise.toml and mise.lock is not used by a task, hook or CI; setup needs `mise trust && mise install --locked` before any task.
