---
status: accepted
date: 2026-12-16
read_if:
  - you change the hooks or the CI job
refs:
---

# D-WO4W2ON33AWJCDHG dp check runs in the local hooks only, not in CI

## Context
dev-proc's refs into other repos (pomarlang, skelly, skelly-assets) resolve through each person's global git config, which a CI runner does not have.

## Decision
`dp check` runs in the local pre-commit and pre-push hooks only, never in CI (owner, 2026-12-16).

## Why
The work documents are written and checked where the agents work; making a runner resolve them would mean installing dev-proc and checking out three more repos for a check the hooks already make before anything is pushed.

## Consequences
- CI runs the code checks, tests and build, not the dev-proc lint.
- A push made without the hooks installed reaches the remote unchecked by dev-proc, so installing them is part of setting up a checkout.
