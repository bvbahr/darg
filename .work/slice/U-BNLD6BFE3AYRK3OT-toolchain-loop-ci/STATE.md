---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - claude
created: 2026-12-16
success_criteria:
  - c3c 0.8.7 is pinned through mise with its checksum in mise.lock, and the sdl3 and opengl bindings are copied into the repo from c3lang/vendor at bd2c686 with that commit recorded; a clean checkout builds darg with mise tasks on this host and in the C3 CI job, with build output under DARG_BUILD and nothing written into the checkout
  - Running darg opens an SDL3 window with a GL context and draws a lit primitive moved by a fixed-step simulation, interpolated between steps behind a follow camera, shown in screenshots captured under Xvfb; the simulation gets input only as commands, from keyboard and gamepad, and reads no device, window or clock
  - 'A CPU-only test entry steps the simulation with no window, no input and no GPU, and runs in CI with no display; it holds the Goose S1 scenarios: whole steps give exact elapsed time, the same commands give a bit-identical pose, interpolation gives the previous, middle and current pose at 0, 0.5 and 1, the camera eases and goes round a reversing subject, bindings map devices to commands, and bad tuning is refused naming its key'
  - A boundary check fails a change in which the simulation's modules reach a device, the window, the renderer, the clock or the filesystem, shown by a negative case per forbidden root
  - The line states its minimum SDL3 (3.2.10), and a check fails a change that calls a binding function that SDL3 lacks, shown by a deliberate call it refuses
  - The pre-commit hook runs on a copy of what is staged and blocks on the C3 compile of every target, the boundary, SDL3 and pin checks, the licence lint and dp check; every pull request into c3 runs the same checks, the headless tests and the windowed build in a C3 CI job, and the slice's pull request shows them green
  - PILLARS.md names what enforces each pillar on this line and where a Goose check has no C3 counterpart; README.md says how to set up, build, run and test the C3 line; AGENTS.md says how agents work here
  - A learning records the slice's evidence on the five evaluation dimensions, separating what C3 causes from what mise, SDL3, GL, Mesa or the vendor bindings cause
---

# slice/toolchain-loop-ci

## Purpose
Give the C3 line a reproducible toolchain, a fixed-step simulation and render loop behind the input-command boundary, blocking checks and a CI job on every pull request into c3, so every later slice builds on it.

## Scope
In: the C3 toolchain pin and the vendored sdl3 and opengl bindings; the mise file tasks to build, run, test and check; a fixed-step simulation with a stand-in primitive moved by its own integration (Box3D arrives with B) behind the input-command boundary; a CPU-only test entry; the boundary check; the minimum SDL3 and the check against calls it lacks (from B-QLGHOC5ZWSHJNP4D); the pre-commit hook and the C3 CI job on pull requests into `c3`; PILLARS.md, README.md and AGENTS.md for the C3 line. The window part (SDL3 window, GL context, the render loop interpolating between steps, the shared transform, render and camera contract, keyboard and gamepad) is the slice's last step.
Out: Box3D and its binding (slice B, beside this one); the vehicle, the course and their content readers (wave A); a source formatter (the owner's call on sheet c3-m1-calls; a task of its own if the owner picks one); other platforms.

## Context & constraints
- Goose original: U-76UT6GGOXOEKRJB3, its acceptance and evidence at `git show 2af785a^:.work/slice/U-76UT6GGOXOEKRJB3-toolchain-loop-ci/STATE.md`; its tests at d4e4fb3 (src/tests/sim_tests.goose, input_tests.goose, pose_tests.goose, tuning_tests.goose; the boundary was mise-tasks/boundary). Port the scenarios and bounds, not the code. The milestone's PLAN.md lists what is kept, recomputed and dropped.
- Binding: D-73CFM6YJXEGNM6FO (c3c 0.8.7 through mise with mise.lock; bindings copied from c3lang/vendor bd2c686, never vendor-fetch; mise file tasks; Linux; a C3 CI job of its own); D-YD3AIBGP4RRUNQEF; D-F3G7J4PTL2L7V7IN (commands only into the simulation); D-3AVGS3PLOADD4OHI (+z forward, +y up); D-VYHUNOROGJHUMLAJ (pillars); D-XNEH4PPE6B2WOPZU (typed partial overrides: the loader keeps every key known).
- The spike's findings: L-VH5YDMTO6IOQF74F (mise's github backend), L-QH7BMXYATZWWJVGM (a call to a function SDL 3.2.10 lacks fails only at link), L-W4Z77A4SPZGU4QU3 (the GL binding links libGL; null pointers before init), L-Z4QH5H2XNEHIAUN7 (C3 syntax refusals), L-TT4KOVHUOS4ALAVL (Mesa gives a newer context; capture through BMP). Its program and evidence: darg's shelf, c3-sdl3-gl-spike.
- Hooks: L-377SYW5ND7IZYQXZ (core.hooksPath), L-LFM3TBTZALMDLX5Z (unset GIT_DIR in hooks), pomar L-PRAXW2ORLT2LCECF (hooks across worktrees). CI precedents from pomar, inputs only: D-7BBKXTFJTUQJVHSQ (a Debian 13 container pinned by digest), D-GLYVNFVVMUSZ3XRD (SDL3 3.2), D-UNQS4ACRPKGABQ33 (the simulation's reach as a closed allowlist), D-WO4W2ON33AWJCDHG (dp check is local only).
- The minimum SDL3 is 3.2.10, the release on this host and in Debian 13; the binding declares 3.5.0. c3c 0.8.7 has no source formatter.
- Starts from c3 with the Goose code gone: `mise run check` holds the licence lint and the vehicle-sources test, the hook is enabled, and no CI job runs yet; the language-free fixtures (fixtures/), content and tools stay.
- Origin: B-QLGHOC5ZWSHJNP4D, from the spike's harvest, folded into this slice (its Done-when is criterion 5): "The C3 line states the minimum SDL3 it supports, and a check (the binding's @cname names against `nm -D` of that libSDL3, or a pinned SDL3 in CI) fails a change that calls a function it lacks." Why: the vendor SDL3 binding declares 70 functions SDL 3.2.10 lacks, and calling one breaks only the link.

## Next
- Brief a coder (role from agent-herder.local.toml) in a worktree: the toolchain pin, the vendored bindings and the build task first; then the simulation, the command boundary and the headless tests; then the checks, the hook and CI; the window last.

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
- 2026-12-16 B-QLGHOC5ZWSHJNP4D folded in (criterion 5) and dropped
