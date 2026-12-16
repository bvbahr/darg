---
status: accepted
date: 2026-12-16
read_if:
  - you add a script people or CI run
  - you wonder whether something belongs in tools/ or mise-tasks/
refs:
  - mise-tasks
  - tools/check-imports.py
---

# D-7BWXSTCG3NK75632 tools/ keeps only the helpers the tasks call

## Context
Moving the pomar line to mise (D-LGNLMR4UCZJ6ZWNQ) left the scripts under tools/ that people, hooks and CI ran, next to helpers that only tasks call.

## Decision
- Every script a person, hook or CI runs is a task in mise-tasks/.
- tools/ holds only what tasks call, and nothing that is run by hand.

## Why
Where a script lives says how it is used, so a person finds every entry point with `mise tasks` and nothing under tools/ is run by hand.

## Consequences
A new entry point is a task, never a script under tools/; docs and hooks name the task; a helper only a task calls may sit in tools/.
