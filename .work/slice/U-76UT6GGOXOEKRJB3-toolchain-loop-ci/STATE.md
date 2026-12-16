---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Goose's compiler and every package it uses (physics, gfx) are pinned to commits, and a clean checkout builds them and darg on Linux and on GitHub's Ubuntu runner, with build output under /scratch/$USER/darg locally and runner-writable paths in CI
  - Running darg opens a window with a primitive moved by a fixed-step simulation, drawn with interpolation between steps; the simulation gets input only as commands, from keyboard and gamepad
  - A CPU-only test entry point steps the simulation with no gfx and no input, and runs in CI with no display and no GPU
  - A pre-commit hook blocks on goose check, goose format --check, reuse lint and dp check; every pull request runs goose check, goose format --check, reuse lint and the tests in GitHub Actions, and the PR shows them green
  - PILLARS.md states the five adopted pillars, each with its reason and the file that enforces it; README.md says how to build and run; AGENTS.md says how agents work here
---

# slice/toolchain-loop-ci

## Purpose
Give darg a reproducible Goose toolchain, a fixed-step simulation and render loop behind an input-command boundary, blocking checks and CI on every pull request, so every later slice builds on it.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
Brief a Sonnet coder in a worktree for the toolchain pin and build first, then the loop and input boundary, then checks and CI.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Toolchain pin: the compiler is the `toolchain/goose` submodule at b5b45a59e3d06d27eb496a5c4cc8bcf710f7aac6 (upstream master at the time); `mise run toolchain` builds it into `/scratch/agent2/darg/goose-<commit>` and refuses a checkout that is not the recorded commit. Packages are pinned by full commit in the root files' import lines: physics 805ad8698593e2f7fb05d7b3f62d8cf75b6e435f, gfx 73c712244c647d399330fbb774eab91db96da8af (what the compiler's blessed `v5` tag peels to, from `git ls-remote https://github.com/aardappel/goose_gfx`). The compiler is built with no builtin packages, so nothing but these lines decides which packages are used.
- Headless tests: `mise run test` runs `src/tests.goose`, which imports physics only (no gfx, no device), and prints `all checks passed` with exit 0 (47 checks: bad tuning refused at load by key, a command moves the box, 2 * step_hz steps elapse exactly 2.0 s, the same commands give a bit-identical pose, bindings and stepper). The run needs no DISPLAY.
- Windowed entry: `xvfb-run -a mise run run -- --frames 120` builds `src/darg.goose` with `goose build` and opens a real X window on software Vulkan for 120 frames, exit 0; `GOOSE_GFX_HEADLESS=1 goose run src/darg.goose -- --frames 30` also exits 0. Not seen on a physical display or with a physical gamepad, which this host lacks.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the Goose compiler is pinned as a git submodule (toolchain/goose) and built without builtin packages by a mise task into a commit-keyed directory under /scratch/$USER/darg, and each package is pinned by full commit hash in the root files' `import name from "...@<commit>"` lines (never a tag). A submodule makes the pin git's own, verifiable fact with no second file to drift; leaving GOOSE_BUILTIN_LIBS off keeps the pins in darg's source, where `mise run pins` can compare them, instead of in src/blessed.txt where a tag can move.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 toolchain pinned and built; first `goose run` of a package fetches it into GOOSE_HOME under /scratch
- 2026-12-16 simulation core, input boundary, windowed and headless entry points in
