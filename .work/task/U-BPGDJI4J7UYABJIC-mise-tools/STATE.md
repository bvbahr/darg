---
phase: finalize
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
astra reviews; the owner judges the survey below (python3 and the git/curl/tar/sha256sum host tools).

## Evidence
- Tools surveyed. Pinned in mise.toml: cmake, uv, reuse (as before), node 26.12.1, actionlint 1.7.12 and shellcheck 0.11.0 (new: `mise run check` lints the workflows). Host tools, not pinned: the Goose compiler (submodule); git, curl, tar, sha256sum, flock, make and the C/C++ compiler (apt/base system, as the apt packages); python3 (the scripts use only the standard library, and a mise python's global shims shadow python3 in every other checkout on a host; vehicle-sources and render-smoke run plain `python3`, only the test's inline Python uses `-I`); dp (dev-proc, local only, not on CI). goosew stays outside mise: it is a separately checksummed compiler archive with a bundled runtime, fetched by `goosew-fetch` and verified against its own pin, which a mise tool entry would duplicate.
- mise.lock: version and checksum per tool for linux-x64, linux-arm64, macos-arm64, macos-x64 (`mise lock --platform ...`). CI jobs install with MISE_LOCKED=true, so a tool the lock lacks fails.
- node: pinned in mise.toml; the shadow-wasm job installs only node (`install_args: node`) from the lock and runs `mise run shadow-wasm`; the main job installs and checks the whole set. Locked mode is set in CI only (MISE_LOCKED in the workflows), not in mise.toml.
- Workflows, hook, README and AGENTS.md call no `bash mise-tasks/...` or `mise exec`. The hook runs `mise run check` from the checkout with `DARG_CHECK_TREE` naming its copy of what is staged; the task, tools and environment come from the checkout, its inputs from the copy, and the copy's own mise.toml is never used. The hook also refuses when mise.toml, mise-tasks/toolchain or mise-tasks/check differ from what is staged.
- Hook isolation, both ways, through real commit attempts: a badly formatted src/darg.goose staged with the working copy restored to good was refused (`goose format --check` named src/darg.goose, exit 1); the good version staged with the working copy badly formatted committed (this commit), the unstaged edit neither hiding nor causing a failure.
- `mise run check` and `mise run test` pass.
- PR #53: CI green on e301484 (checks, headless tests, windowed build, render smoke); shadow-wasm installs only the locked node (its later Shadow run step fails as it did before this task). Independent review (gpt-6.3-astra) approved in round 3.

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
- 2026-12-16 tools pinned, lock written, workflows moved onto `mise run`
- 2026-12-16 Re-review: the shadow-wasm job's tasks auto-installed the unlocked rest of mise.toml; locked mode and no task auto-install now hold for the whole job. actionlint is skipped, not run bare, when no workflow exists.
- 2026-12-16 Reviewed in three rounds and approved; finalizing.
- 2026-12-16 phase execute → finalize
