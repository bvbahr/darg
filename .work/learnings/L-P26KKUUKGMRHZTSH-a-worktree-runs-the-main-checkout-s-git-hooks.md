---
date: 2026-12-17
read_if:
  - you are changing or testing a git hook from a worktree
refs:
  - mise-tasks/setup
  - .githooks/pre-push
---

# L-P26KKUUKGMRHZTSH A worktree runs the main checkout's git hooks

## Observation
`mise run setup` sets `core.hooksPath` in the repo's shared config, and every worktree shares that config. A worktree's commits and pushes therefore run the main checkout's `.githooks`, not the ones being edited in the worktree.

## Why it matters
A hook change tested by an ordinary commit in a worktree is not tested at all; pass `-c core.hooksPath=$PWD/.githooks` to git to run the worktree's own. A branch picks up a hook change only once the main checkout has it. This stops being true if setup sets the path per worktree.
