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
- Every task people, hooks or CI run is a mise task, and every tool the tasks use that mise can manage is pinned with a committed checksum. System packages from apt stay outside mise on purpose.
- Installs refuse a tool the lock cannot vouch for; the lock's pomar checksum is the digest the old pin held.
- The pin policy of D-DZYKDUKDU4SMWJHG stands: pinned, bumped on purpose with the suite green. It is not superseded.

## Why
One way to set up and run on all three lines, so a lane reads setup once and every tool arrives at a version and a checksum that are committed, not whatever a download was. A lock that only records what it downloaded would pin nothing (L-AC3YKILBAV2KOJ5J).

## Consequences
A pin bump is a change of its own, reviewed with its checksums; a tool that mise can manage is not taken from the host; setup trusts and installs before any task.
