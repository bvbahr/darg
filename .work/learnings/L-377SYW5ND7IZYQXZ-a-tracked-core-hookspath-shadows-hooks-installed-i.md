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

A linked worktree shares the main checkout's git config, and there core.hooksPath has held an absolute path that does not exist, so a commit ran no hook at all; `git -c core.hooksPath=.githooks commit` runs darg's own.

## Why it matters
An installed hook that never runs looks like a passing one.
