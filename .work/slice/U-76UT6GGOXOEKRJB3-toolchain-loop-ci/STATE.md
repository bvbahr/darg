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
- 2026-12-16 Sonnet coder's work rebased onto main, checks and tests green locally; draft PR https://github.com/bvbahr/darg/pull/1 opened (gh needs -R bvbahr/darg here: its default repo is mork); Opus render step started.
