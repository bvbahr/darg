---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - claude
created: 2026-12-16
success_criteria:
  - c3c 0.8.7 is pinned through mise with its checksum in mise.lock, and the sdl3 and opengl bindings are copied into the repo from c3lang/vendor at bd2c686 with that commit recorded; a clean checkout builds darg with mise tasks on this host and in the C3 CI job, with build output under DARG_BUILD and nothing written into the checkout
  - Running darg opens an SDL3 window with a GL context and draws a lit primitive moved by a fixed-step simulation, interpolated between steps behind a follow camera, shown in screenshots captured under Xvfb; the simulation gets input only as commands, from keyboard and gamepad, and reads no device, window or clock
  - 'A CPU-only test entry steps the simulation with no window, no input and no GPU, and runs in CI with no display; it holds the Goose S1 scenarios: whole steps give exact elapsed time, the same commands give a bit-identical pose, interpolation gives the previous, middle and current pose at 0, 0.5 and 1, the camera eases and goes round a reversing subject, and bindings map devices to commands'
  - 'content/tuning.json is read whole by one typed loader that knows every key the file holds (step_hz, gravity, vehicle, input, stand_in), the vehicle section typed by shape and range although nothing uses it before S4; an unknown, missing, duplicated or out-of-range key refuses the whole file naming its dotted key, with a test per refusal; the fixed step takes its rate only from step_hz, and tests reach the game''s step through one shared entry, never a copy of the rate'
  - Digital steering assistance (a held key moves towards the lock at the input section's rate, returns faster on release, and reaches less lock with speed) lives on the input side of the command boundary, takes the frame's time and the last step's speed as arguments, and has a test per behaviour
  - A boundary check fails a change in which the simulation's modules reach a device, the window, the renderer, the clock or the filesystem, shown by a negative case per forbidden root
  - The line states its minimum SDL3 (3.2.10), a check fails a change that calls a binding function that SDL3 lacks, shown by a deliberate call it refuses, and the CI job links the windowed target against libSDL3 3.2.10
  - '`mise-tasks/check` runs the C3 compile of every target, the boundary, SDL3 and pin checks, the format check, the licence lint and the vehicle-sources test; the pre-commit hook runs it on a copy of what is staged and then `dp check --staged`; the C3 CI job runs it, the headless tests and the windowed build on every pull request into c3 (dp check is local only), and the slice''s pull request shows the job green'
  - A format check is enforced in `mise-tasks/check` and in CI with a pinned formatter (c3fmt, as the owner chose, find then enforce), a task formats the tree, the tree is formatted, and PILLARS.md names the check
  - PILLARS.md names what enforces each pillar on this line and where a Goose check has no C3 counterpart; README.md says how to set up, build, run and test the C3 line; AGENTS.md says how agents work here
  - A learning records the slice's evidence on the five evaluation dimensions, separating what C3 causes from what mise, SDL3, GL, Mesa or the vendor bindings cause
---

# slice/toolchain-loop-ci

## Purpose
Give the C3 line a reproducible toolchain, a fixed-step simulation and render loop behind the input-command boundary, blocking checks and a CI job on every pull request into c3, so every later slice builds on it.

## Scope
In: the C3 toolchain pin and the vendored sdl3 and opengl bindings; the mise file tasks to build, run, test and check; a fixed-step simulation with a stand-in primitive moved by its own integration (Box3D arrives with B) behind the input-command boundary; a CPU-only test entry; the boundary check; the minimum SDL3 and the check against calls it lacks (from B-QLGHOC5ZWSHJNP4D); the pre-commit hook and the C3 CI job on pull requests into `c3`; PILLARS.md, README.md and AGENTS.md for the C3 line. The window part (SDL3 window, GL context, the render loop interpolating between steps, the shared transform, render and camera contract, keyboard and gamepad) is the slice's last step.
Also in: the typed reader of content/tuning.json, whole; the format check with a pinned formatter.
Out: Box3D and its binding (slice B, beside this one); what the vehicle section's values mean, the vehicle, the course and their content readers (wave A, S4); other platforms.

## Context & constraints
- Goose original: U-76UT6GGOXOEKRJB3, its acceptance and evidence at `git show 2af785a^:.work/slice/U-76UT6GGOXOEKRJB3-toolchain-loop-ci/STATE.md`; its tests at d4e4fb3 (src/tests/sim_tests.goose, input_tests.goose, pose_tests.goose, tuning_tests.goose; the boundary was mise-tasks/boundary). Port the scenarios and bounds, not the code. The milestone's PLAN.md lists what is kept, recomputed and dropped.
- Binding: D-73CFM6YJXEGNM6FO (c3c 0.8.7 through mise with mise.lock; bindings copied from c3lang/vendor bd2c686, never vendor-fetch; mise file tasks; Linux; a C3 CI job of its own); D-YD3AIBGP4RRUNQEF; D-F3G7J4PTL2L7V7IN (commands only into the simulation; digital steering assistance on the input side); D-WLIIH7NBQGAYV46D (the game's step from content/tuning.json's step_hz, one shared entry for tests; its 8 solver sub-steps arrive with Box3D); D-3AVGS3PLOADD4OHI (+z forward, +y up); D-VYHUNOROGJHUMLAJ (pillars); D-XNEH4PPE6B2WOPZU (typed partial overrides: the loader keeps every key known).
- The spike's findings: L-VH5YDMTO6IOQF74F (mise's github backend), L-QH7BMXYATZWWJVGM (a call to a function SDL 3.2.10 lacks fails only at link), L-W4Z77A4SPZGU4QU3 (the GL binding links libGL; null pointers before init), L-Z4QH5H2XNEHIAUN7 (C3 syntax refusals), L-TT4KOVHUOS4ALAVL (Mesa gives a newer context; capture through BMP). Its program and evidence: darg's shelf, c3-sdl3-gl-spike.
- Hooks: L-377SYW5ND7IZYQXZ (core.hooksPath), L-LFM3TBTZALMDLX5Z (unset GIT_DIR in hooks), pomar L-PRAXW2ORLT2LCECF (hooks across worktrees). CI precedents from pomar, inputs only: D-7BBKXTFJTUQJVHSQ (a Debian 13 container pinned by digest), D-GLYVNFVVMUSZ3XRD (SDL3 3.2), D-UNQS4ACRPKGABQ33 (the simulation's reach as a closed allowlist), D-WO4W2ON33AWJCDHG (dp check is local only).
- The minimum SDL3 is 3.2.10, the release on this host and in Debian 13; the binding declares 3.5.0. Only the link catches a missing function, so the CI image carries 3.2.10 and links against it.
- c3c 0.8.7 has no formatter of its own; the owner's call (sheet c3-m1-calls, question formatter) was to find a third-party one with a cursory look and enforce it, forking only if needed.
- PILLARS.md's static-analysis pillar requires a typecheck of every entry point, a format check and the pin checks in `mise-tasks/check` and in the CI job.
- Starts from c3 with the Goose code gone: `mise run check` holds the licence lint and the vehicle-sources test, the hook is enabled, and no CI job runs yet; the language-free fixtures (fixtures/), content and tools stay.
- Origin: B-QLGHOC5ZWSHJNP4D, from the spike's harvest, folded into this slice (its Done-when is the minimum-SDL3 criterion): "The C3 line states the minimum SDL3 it supports, and a check (the binding's @cname names against `nm -D` of that libSDL3, or a pinned SDL3 in CI) fails a change that calls a function it lacks." Why: the vendor SDL3 binding declares 70 functions SDL 3.2.10 lacks, and calling one breaks only the link.

## Next
- Everything is built; the draft pull request is #37. What remains is its job green on the final commits (it was green on 95d6d60), and the owner's merge.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- CI: GitHub's job on 95d6d60 is green, https://github.com/bvbahr/darg/actions/runs/49840543743/job/153572669690.
- Headless tests: `mise run test` with DISPLAY unset, 43 passed (tuning and look loaders and their refusals, the stand-in simulation through the shipped tuning's rate, pose, stepper, bindings with steering assistance, camera, model transform).
- Window: `darg --demo --frames N --screenshot F.bmp` under `xvfb-run` with `LIBGL_ALWAYS_SOFTWARE=1` draws the lit cube on the gridded ground behind the follow camera; captures in /scratch/agent1/darg/U-BNLD6BFE3AYRK3OT/shots.

- Checks: `mise run check` exits 0 and runs compile (every project.json target, `c3c -C build`; a type error in src/sim made it exit 1), boundary and boundary-test (33 cases, among them a path with its tokens apart or over lines and `$eval` and `$evaltype`: an exact allowlist of audited std modules, every forbidden root, `$$` builtins, `$exec`, `$embed`, `$include`, extern and asm, the .c3, .c3i and .c3t suffixes, a module declared under darg::sim outside src/sim, a chain such as `uuid::generate_v7` reached through `import std::math`), pins and pins-test (c3c 0.8.7 in mise.toml, its sha256 in mise.lock, vendor/ tree digests against toolchain/vendor.json, both bindings required in the manifest; a manifest without an entry, with a wrong digest or a short commit is refused), sdl3 and sdl3-test (a call to getSystemPageSize, which the binding declares and libSDL3 3.2.10 lacks, is refused naming SDL_GetSystemPageSize; init passes; an object directory with no objects and a required call the objects lack are refused; the game's objects are built in a fresh directory and must reference SDL_Init, SDL_CreateWindow, SDL_GL_CreateContext and SDL_GL_SwapWindow), reuse lint, vehicle-sources-test, format and format-test (below).
- Format: lmichaudel/c3fmt at 403c67d (MIT, v0.3.3, written in C3) is built by `mise-tasks/format` with the line's c3c and tree-sitter 0.26.9 (both fetched by full commit and verified before building; cmake and a C compiler), in a directory of its own renamed into the cache so concurrent checkouts cannot take each other's build, over every .c3, .c3i and .c3t file given by path (format-test refuses an unformatted file of each suffix and accepts it formatted), configured by `.c3fmt`, and run in check mode by `mise run check`; the clang-format gist (as C++) was tried and rewrote C3 syntax (`String? f` became `String ? f`, `=>` became `= >`, `~` spaced), so it was dropped. c3fmt needed no fork: its config sets tabs, Allman braces, a final newline and no column alignment; it wraps long calls and one-value-per-line arrays badly, so a line limit of 200 and `// c3fmt off` around the cube's vertex table and the attribute chain are used.

- CI: .github/workflows/c3.yml runs `mise run check`, the headless tests, the windowed build and `mise run smoke` (a few frames under Xvfb, the frame read back and judged) in the Debian 13 container pinned by digest, with libsdl3 locked to 3.2.10 in toolchain/apt-packages.txt and DARG_REQUIRE_MINIMUM_SDL3=1 making any other libSDL3 fail the SDL3 check.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the stand-in body's push, brake, drag, spawn height and extent are the tuning's `stand_in` section, and the ground's and body's colours and the ground's size are the look's `ground` and `stand_in` sections, since a designer's number is content; the one `stand_in.half_extent` is both the collision extent and the drawn size; S2 replaces the body with Box3D and the vehicle section
- [x] learning: C3's fault return, int/sz/usz casts, the `out/` default and the demo stand-in for a key: in L-G2JK3LBRQMYUIRJS
- [ ] learning: a CI replay in docker with the pinned image found what the Debian container lacks (the `file` package for reuse) before GitHub did; the replay is worth keeping as a step before the first push of a workflow
- [ ] backlog: c3fmt wraps calls it cannot fit by breaking every argument onto a line and lists arrays one value a line; a fix upstream (or a fork) would let the line limit return to 120
- [ ] backlog: tuning overrides (D-XNEH4PPE6B2WOPZU) are not built in S1; the loader's `Reader` is where they attach
- [ ] learning: a boundary scan of source needs an exact allowlist, a rule for every compiled suffix and for where a module may be declared, and the resolution of `::` chains: `import std::math` makes `uuid::generate_v7` callable (shown by compiling it), and `$$sysclock` reads a clock with no import
- [ ] process: one regex rewrite of the loaders' `return x!;` lines was done with a script, against the rule to edit by hand

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 B-QLGHOC5ZWSHJNP4D folded in (criterion 5) and dropped
- 2026-12-16 Review (astra) fixed: the format check or the owner's exception is due before close; the hook and CI both run mise-tasks/check, only the hook adds dp check; CI links the windowed target against SDL3 3.2.10; the tuning loader reads content/tuning.json whole and is the step's one source; steering assistance stays on the input side
- 2026-12-16 Review (astra, second) fixed: the boundary is an exact allowlist; tests take the game's rate from the shipped tuning; the stand-in's numbers and the scene's colours and sizes are validated content with one extent for collision and drawing; numeric overflow names its key and a long direction keeps its direction; the grid is box-filtered and light is linear with one sRGB encode; bit identity is compared per component; a reversing key splits the frame at centre and the loader requires centring faster than steering; the SDL3 and pin checks require what they read and have negative tests; the app checks its SDL calls, skips a zero-size drawable and refuses a capture without a frame count; smoke judges the sky, the ground's grid and the body. The format check is still open.
- 2026-12-16 owner answered the formatter question: find, then enforce; a cursory look at lmichaudel/c3fmt and the clang-format gist (https://gist.github.com/codebrainz/2b1ef2285301fbb8104e2cab2f8c99b3), forking only if needed. c3fmt chosen, pinned and enforced; the owner-exception branch of criterion 9 is dropped
- 2026-12-16 src/ formatted with c3fmt in one commit, 43 tests green after it
- 2026-12-16 the format check runs first after the compile in `mise run check`, so the hook and CI enforce it; cmake and make join the apt packages (the Debian container lacked make, found by the docker replay) and the cache key reads the compiler's version correctly; PILLARS.md, README.md and the learning record it
- 2026-12-16 `stand_in` approved by the lead as the fifth tuning key and folded into criterion 4
- 2026-12-16 the second review's content, simulation, loader, steering, render and app fixes committed; the learning's correctness and performance claims corrected
- 2026-12-16 the third review's fixes (boundary reads paths with apart tokens and refuses `$eval`; the formatter pins and verifies tree-sitter's commit, builds in its own directory renamed into the cache, and covers .c3i and .c3t; the highlight is look content; a capture the run never made fails it; stale claims removed)
- 2026-12-16 coder: toolchain pin, vendored bindings, loaders, stand-in simulation, input, camera, headless tests and the windowed app built
