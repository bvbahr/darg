---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - pomar v0.1.0 is pinned in one file (tag, commit b5e8c70 and the sha256 of the linux-x64 release tarball), fetched and verified into a cache outside the repo, and a clean checkout builds darg on this host and on GitHub's Ubuntu runner, with the runner image, system packages (SDL3 and GL included) and configure flags locked in the repo, and build output under /scratch/$USER/darg locally and runner-writable paths in CI
  - A fixed-step simulation moves a stand-in primitive and takes input only as commands; keyboard and gamepad become commands on the input side, and a check fails the build when a simulation module imports a device, window, render or clock module
  - '`pomar test .` steps the simulation with no window, no GPU and no input, and runs in CI with no display'
  - Pre-commit and pre-push hooks block on `pomar check . --deny-warnings`, `pomar fmt . --check`, reuse lint and dp check; a pomar job of its own in GitHub Actions runs the same checks except dp check, plus `pomar test .` and `pomar build .` of the graphical program, on every pull request into pomar, and this slice's pull request shows it green
  - On SDL3 3.2.10 or later and OpenGL 3.3 core or later, as the renderer spike (U-N7KCLZ2K4L2NWWTC) proved them, running darg opens a window that draws the primitive interpolated between steps through the shared transform, render and camera contract, driven from keyboard and gamepad
  - PILLARS.md states the five adopted pillars, each with its reason and the file that enforces it; README.md says how to build, test and run; AGENTS.md says how agents work here
  - The pull request into pomar is merged after an astra review, and a learning records the slice's evidence on toolchain, development friction, FFI, correctness and performance, separating pomar from its libraries
---

# slice/toolchain-loop-ci

## Purpose
Give darg's pomar line a pinned pomar toolchain, a fixed-step simulation and render loop behind an input-command boundary, blocking checks and a pomar CI job on every pull request into pomar, so every later slice builds on it.

## Scope
In: the toolchain pin and fetch, the project layout, the fixed-step sim with a stand-in primitive, the command boundary and bindings, the headless test entry, the pre-commit hook, the pomar CI job, PILLARS.md, README.md and AGENTS.md; last, the window and render loop on SDL3 and GL.
Out: Box3D (slice U-EYDT2WWLGYPPFMZW), the course, the vehicle, tuning reload (S4), other platforms, a browser build.

## Context & constraints
- Adapted from the Goose line's S1 (U-76UT6GGOXOEKRJB3, retired here; `dp dig U-76UT6GGOXOEKRJB3`). DESIGN.md has what carries over and what changes.
- Binding: D-DZYKDUKDU4SMWJHG (pin, Linux, PRs into pomar, a pomar CI job of its own), D-F3G7J4PTL2L7V7IN (fixed step, command boundary), D-VYHUNOROGJHUMLAJ (the five pillars, checks gate every commit), D-JO7PNQYUUANSDMVD (EUPL-1.2, REUSE).
- The renderer spike, task U-N7KCLZ2K4L2NWWTC, drew with SDL3 3.2.10 and Mesa (branch spike/sdl3-gl); the window step follows its program and findings (DESIGN.md), and its finalize is the spike's own.
- The repo holds only AGENTS.md, REUSE.toml, LICENSES/ and .gitignore outside `.work/`; there is no code and no CI on this branch yet.
- pomar source to read: ~/devel/pomarlang at tag v0.1.0 (README.md, doc/guide.md, doc/std.md, AGENTS.md).

## Next
Steps 1 to 8 and 10 are done on branch pomar-toolchain-loop-ci. Left for the window agent (step 9): src/input/devices.pmr (SDL3 window, GL context, keyboard and gamepad into bindings::Readings, one frame loop that feeds mut stepper.advance, sim::world::step and pose_at(alpha)), the render and camera contract, and an Xvfb smoke step in .github/workflows/pomar.yml (add xvfb, libgl1-mesa-dri and xauth to toolchain/apt-packages.txt). Then open the PR into pomar

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Run with DARG_BUILD=/scratch/agent2/darg/U-AX4RWFYEIX2RPTSY from the worktree top.
- Pin and fetch (criterion 1): toolchain/pomar.pin holds tag, commit, URL and sha256; tools/pomar fetched pomar from an empty cache in 2 s, checks the digest before unpacking and the version after, and reruns in 14 ms. The same script ran from a clean cache inside the pinned Debian 13 container (log: /scratch/agent2/darg/U-AX4RWFYEIX2RPTSY/container/run.log): install-packages, tools/check, tools/pomar test src (37 passed, 0 failed), tools/build, then the binary prints 'darg: SDL3 3.2.10, 60 steps a second'. Not run: GitHub's runner itself.
- Link catches a missing SDL3 function: a call to SDL_GetSystemPageSize (3.4 only) passed pomar check --deny-warnings and failed tools/build with 'undefined reference to SDL_GetSystemPageSize'; reverted.
- Simulation and commands (criterion 2): src/sim/world.pmr moves the stand-in only from a Command; src/input/bindings.pmr maps Readings to commands; tools/check-imports failed on vendor/sdl3, std/time, input/ and ../ imports in src/sim (tried by hand, then removed).
- Headless tests (criterion 3): tools/pomar test src, 37 tests across stepper, pose, frame, world, tuning, bindings and the shipped tuning, no window, GPU or display.
- Hooks (criterion 4): .githooks/pre-commit blocked a staged sim file with an unused import and one with an unformatted function; pre-push and the commit-msg hook are the same mechanism. The CI workflow passes actionlint 1.7.12. The slice's pull request is not open, so its green run is outstanding.
- Window (criterion 5): left for step 9.
- Docs (criterion 6): PILLARS.md, README.md and AGENTS.md written.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: toolchain (pomar): the release archive needs no install. tools/pomar fetches, digest-checks and unpacks it into a digest-keyed cache in 2 s and runs it in place; `pomar --version` prints only 'pomar 0.1.0', so the tag-to-commit pin cannot be verified from the archive and POMAR_COMMIT is provenance only. pomar's C object cache follows XDG_CACHE_HOME, which tools/env points at DARG_BUILD.
- [ ] learning: toolchain (not pomar): reuse 6.3.0 from PyPI fails in a bare Debian 13 container (NoEncodingModuleError) because it wants libmagic or charset-normalizer; installing reuse[charset-normalizer] in its virtualenv fixes it with no system package. Found only by running the CI steps in the pinned container.
- [ ] learning: toolchain (Debian and GitHub, not pomar): Ubuntu 24.04 has no SDL3 package, so CI runs the job in a debian:trixie-slim container pinned by digest on ubuntu-24.04; libsdl3-0 and libsdl3-dev are locked by version, other packages by name only (Debian drops a superseded version, so a locked libc6-dev would fail CI at the next security update). Unverified until a real run: actions/checkout in a container with no git, which downloads an archive instead.
- [ ] learning: friction (pomar): the loop is fast (pomar check 10 ms, fmt --check under 10 ms, test src 0.13 s for 37 tests, debug build 0.12 s, release build 1.6 s, 120 KB debug binary, 709 lines) and its errors name the fix. Costs met: a plain data struct needs every field pub to be built or read across modules; a function returning a type of its own module must be declared on the type (even a test helper: Tuning.valid, Readings.of); there is no struct update syntax, so a test helper with default parameters stands in; allocator forms differ (mut allocator for a *mut parameter, &mut allocator for a local Allocator value, mut arena.allocator() cannot be a temporary); --deny-warnings makes one- and two-letter names (UP, c, s, t) fail; a test needing an arena must itself be #alloc fn.
- [ ] learning: friction (pomar): a _test file's pub helpers reach the tests of every module that imports the tested module, and importing the _test module explicitly is an error; that let one VALID tuning fixture serve sim, bindings and tuning tests without an import.
- [ ] learning: friction (git, dev-proc, not pomar): git exports GIT_DIR and GIT_INDEX_FILE into hooks, which broke dev-proc's cross-repo refs; .githooks/lib unsets them and returns GIT_INDEX_FILE to the commands that read it. core.hooksPath in the shared config made worktrees run the Goose line's hooks, so tools/install-hooks writes it with git config --worktree.
- [ ] learning: FFI (pomar vs SDL3): a call to a function only SDL 3.4 has (SDL_GetSystemPageSize) passed pomar check --deny-warnings and failed tools/build with 'undefined reference', and only once the caller was reachable from main: an unused pub function links nothing. So the CI link proves only the SDL3 calls the program really reaches. sdl3::get_version is an #unsafe extern returning i32 (major*1000000 + minor*1000 + micro).
- [ ] learning: correctness (pomar): every test passed on the first run after it compiled; the checker caught what would be silent elsewhere (let mut never changed, undeclared op::eq on a struct compared in a test, unused imports and private functions under --deny-warnings). json::as_int returns none for 50.5, so an integer key is refused with 'must be an integer'; floats print as 0.0 in messages.
- [ ] learning: performance: nothing to measure at 709 lines beyond the timings under friction; the stepper's spiral guard (8 steps a frame) and determinism (same commands, same pose) are tested, not timed. pomar and its libraries are not separable yet since no GL or SDL call runs per frame.
- [ ] decision: CI environment: Debian 13 container by digest on ubuntu-24.04, SDL3 from the package at 3.2.10, no source build (D-GLYVNFVVMUSZ3XRD already covers the later source build). Lighter packages locked by name only; the owner may prefer a snapshot.debian.org lock for full reproducibility at the cost of a slower, flakier apt.
- [ ] decision: the pomar project folder is src/, not '.': check, fmt, test and build take src so the kept spike/ and tools/ are not walked; every other check (reuse, import check) covers the repo. If spike/ is removed at the spike's finalize, '.' would also work.
- [ ] backlog: step 9 (window, render loop, camera contract, gamepad, Xvfb smoke) is the remaining S1 work; also an automated test of tools/check-imports (it was exercised by hand only) and a hook test.
- [ ] backlog: pin reuse's dependencies by hash (pip install --require-hashes) if supply-chain strictness matters; reuse is pinned by version only.
- [ ] process: the branch name pomar/toolchain-loop-ci in the brief cannot exist beside the branch pomar (git refs are files); used pomar-toolchain-loop-ci.

## Log
- 2026-12-16 initialized
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's S1 (U-76UT6GGOXOEKRJB3) and adapted to pomar
- 2026-12-16 carry-over review and spike results: CI builds the graphical program, locks runner image, packages and configure flags, and maps dp's cross-repo refs; window step pinned to SDL3 >= 3.2.10 as the spike proved
- 2026-12-16 phase initialize → execute
- 2026-12-16 toolchain: pomar v0.1.0 pinned in toolchain/pomar.pin and fetched by tools/pomar into a digest-keyed cache under DARG_BUILD (/scratch/agent2/darg/U-AX4RWFYEIX2RPTSY here); reuse 6.3.0 pinned in toolchain/reuse.pin and installed by tools/reuse into its own virtualenv. Branch is pomar-toolchain-loop-ci: the name pomar/toolchain-loop-ci cannot exist beside the branch pomar
- 2026-12-16 sim: src/sim (fixed-step Stepper with alpha, Command, Pose, World stand-in primitive in the +y up, +z forward, +x left frame), src/content (shared Reader, Tuning), src/input (Readings to Command bindings; devices only names the SDL3 version until step 9), content/tuning.json; 37 headless tests
- 2026-12-16 CI environment decided: a Debian 13 container (debian:trixie-slim by digest 8aa5a7bf) on ubuntu-24.04, because Ubuntu 24.04 has no SDL3 package and the container carries the 3.2.10 the spike proved; no source build of SDL3 (D-GLYVNFVVMUSZ3XRD). libsdl3-0 and libsdl3-dev are locked by version in toolchain/apt-packages.txt, the other packages only by name under the image digest
- 2026-12-16 checks, hooks and CI: tools/check (pomar check --deny-warnings, fmt --check, reuse lint, tools/check-imports) runs in .githooks/pre-commit on the staged snapshot, in pre-push on HEAD, and in .github/workflows/pomar.yml; dp check only in the hooks. Hooks are installed per worktree by tools/install-hooks (core.hooksPath in worktree config)
- 2026-12-16 the workflow's steps were run in the pinned container on this host from a clean cache (install-packages, check, test, build, start the binary): all green after tools/reuse gained reuse[charset-normalizer], which the container lacked libmagic for
- 2026-12-16 docs: PILLARS.md names the five pillars with their enforcing files, README.md the build, test and run steps, AGENTS.md the tools and the per-worktree hook install
