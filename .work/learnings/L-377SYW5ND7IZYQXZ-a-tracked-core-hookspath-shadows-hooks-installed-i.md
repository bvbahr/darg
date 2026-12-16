---
date: 2026-12-16
read_if:
  - you install or change git hooks
refs:
  - .githooks/commit-msg
---

# L-377SYW5ND7IZYQXZ A tracked core.hooksPath shadows hooks installed into .git/hooks

## Observation
A repository whose core.hooksPath points at a tracked hooks folder never runs hooks installed into .git/hooks, dev-proc's included; darg's commit-msg hook carries the trailer lint instead.

## Why it matters
An installed hook that never runs looks like a passing one.
