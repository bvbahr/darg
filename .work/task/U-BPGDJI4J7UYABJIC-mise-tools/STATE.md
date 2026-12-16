---
phase: execute
parent: U-H2GKZYCQLINLK324
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - Every tool the tasks, the hooks and CI call comes from mise.toml, or the item records why it cannot (the Goose compiler is built from its submodule; the system packages stay with apt)
  - mise.lock holds each tool's version and checksum, and CI installs from it
  - node, which shadow-wasm runs, is pinned in mise.toml rather than on the CI job's command line and in the owner's user config
  - Every task the hooks, CI and the docs invoke runs as `mise run <task>`, never by calling a mise-tasks script or a tool directly
---

# task/mise-tools

## Purpose
The owner asked (2026-12-16) that every task and tool of the Goose line run through mise, so setup and invocation read the same locally, in the hooks and in CI.

## Scope
In: mise.toml tools and mise.lock; CI workflows, the pre-commit hook and README/AGENTS invocations moved onto `mise run`; node pinned for shadow-wasm.
Out: bumping any tool's version (a change of its own, D-23IZ7YJAH4XQ4H5O); the Goose compiler (built from its submodule); apt system packages; skelly-golden (a TypeScript test run in skelly's checkout, not darg's).

## Context & constraints
Tasks already live in mise-tasks/ as file tasks. CI's shadow-wasm job calls `bash mise-tasks/goosew-fetch` and `mise exec node@26.12.1 -- bash mise-tasks/shadow-wasm`. The pre-commit hook and CI must stay green.

### Origin
Promoted from backlog: B-BFVQOMXALPUSPHMJ Bring the Goose line's remaining tools under mise, locked

### Why
The owner wants mise as the one manager of tasks and tools on all three lines (2026-12-16), so a lane's setup reads the same everywhere and every tool arrives at a pinned, checked version. The Goose line already runs its tasks as mise file tasks and pins cmake, uv and reuse in mise.toml, but some of what it runs still arrives another way, and nothing is locked by checksum.

### Done-when
- Every tool the tasks, the hooks and CI call comes from mise.toml, or the item records why it cannot (the Goose compiler is built from its submodule; the system packages stay with apt)
- mise.lock holds each tool's version and checksum, and CI installs from it
- node, which shadow-wasm runs, is pinned in mise.toml rather than on the CI job's command line and in the owner's user config

### Notes
Seen on 2026-12-16: no mise.lock; locally node comes from ~/.config/mise/config.toml, in CI from `mise exec node@26.12.1`; goosew arrives through the goosew-fetch task. A bump stays a change of its own (D-23IZ7YJAH4XQ4H5O).


## Next
a pi Sonnet coder implements the criteria; astra reviews

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
