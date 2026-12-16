---
phase: finalize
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
- Toolchain pin: the compiler is the `toolchain/goose` submodule at b5b45a59e3d06d27eb496a5c4cc8bcf710f7aac6 (upstream master at the time); `mise run toolchain` exports that commit once to `/scratch/agent2/darg/goose/<commit>/src`, builds it into `.../build` beside it, and refuses a checkout that is not the recorded commit. Packages are pinned by full commit in the root files' import lines: physics 805ad8698593e2f7fb05d7b3f62d8cf75b6e435f, gfx 73c712244c647d399330fbb774eab91db96da8af (what the compiler's blessed `v5` tag peels to, from `git ls-remote https://github.com/aardappel/goose_gfx`). The compiler is built with no builtin packages, so nothing but these lines decides which packages are used.
- Headless tests: `mise run test` runs `src/tests.goose`, which imports physics only (no gfx, no device), and prints `all checks passed` with exit 0 (100 checks: the shipped tuning and look load; mutations of the tests' own fixtures are refused at load by dotted key, among them a key given twice and a number beyond f32; a command moves the box along +z, 2 * step_hz steps elapse exactly 2.0 s, the same commands give a bit-identical pose; interpolation gives the previous pose at alpha 0, the current at 1 and the midpoint at 0.5; the camera rests behind and above its subject, eases by its smoothing time, and goes round a subject that reverses and backs through it, keeping min_distance along the ground and the subject on screen, where straight-line easing fails three of those checks; bindings and stepper). The run needs no DISPLAY.
- Drawing (criterion 2): `src/view.goose` draws the box lit and shaded at `pose::between(previous, current, alpha)` (position lerp, rotation slerp) on a gridded ground, through `src/render.goose` (a list of meshes with transforms and colours) and a follow camera (`src/camera.goose`) tuned by `content/look.json`. Captured with `xvfb-run -a` on lavapipe by `/scratch/agent2/darg/U-76UT6GGOXOEKRJB3-render/tools/capture.py`, which sends keys through XTest and has darg save its last frame (`--frames N --screenshot PATH`):
  - `/scratch/agent2/darg/U-76UT6GGOXOEKRJB3-render/rest.png` (300 frames, no input): the box square and centred, its top lit brighter than its face, the 1 m grid running to a horizon under the sky.
  - `/scratch/agent2/darg/U-76UT6GGOXOEKRJB3-render/moving.png` (1000 frames, W held from 0.2 s): the box smaller and further down the grid, away from the camera along +z, the camera following behind.
  - `/scratch/agent2/darg/U-76UT6GGOXOEKRJB3-render/turned.png` (1000 frames, D held, from a copy of the content with friction 1.5 so the push tips the box over): the box tipped about a tilted axis, its top, front and side lit differently and the side away from the light darkest, edges straight and the cube unstretched; the camera has yawed to follow its heading. The horizon's slant is the finite ground's receding edges, not camera roll (the camera's up is the world's).
  - `/scratch/agent2/darg/U-76UT6GGOXOEKRJB3-render/reversing.png` (700 frames, W then S held): the box pushed back towards the camera, the view intact. The box slides without turning, so the camera's reversal round a subject is proven by the headless tests, not on screen.
  - All four were recaptured after the camera began easing round its subject, with the ambient sky tint as content.
- Windowed entry: `xvfb-run -a mise run run -- --frames 120` builds `src/darg.goose` with `goose build` and opens a real X window on software Vulkan for 120 frames, exit 0; `GOOSE_GFX_HEADLESS=1 goose run src/darg.goose -- --frames 30` also exits 0. Not seen on a physical display or with a physical gamepad, which this host lacks.
- Checks: `.githooks/pre-commit` (enabled by `mise run setup`, which sets core.hooksPath) runs the checks `mise run check` runs (goose check on both entry points, `goose format --check src`, `reuse lint`, the pin check and its regression check) on a `git checkout-index` copy of what is being committed, under DARG_OUT/staged, then `dp check --staged`. A badly formatted file staged and then deleted from the working tree fails the hook, which a working-tree check would pass. The environment and compiler come from the checkout, so the hook first refuses a commit whose mise.toml or mise-tasks/toolchain differ from what is committed (an unstaged edit dropping src/tests.goose from DARG_ENTRY_POINTS is refused), and one whose selected compiler revision is not the committed submodule pin, reading git's alternate index when it gives one. Run by hand it exits 0 on a clean tree; with an unformatted `src/zz_bad.goose` `mise run check` exits 1; with one pin changed by a digit `mise run pins` fails; with tests.goose's physics declaration dropped it fails naming the module that imports physics. The pin check reads imports from the compiler's own tokens (`goose --tokens`), so comments, layout and identifiers are the compiler's, and refuses any import it cannot place: a path-sourced package, a name that is no file, package or standard module, a form it does not know. `mise run check` also runs `mise-tasks/pins-test`, which breaks a copy of src seven ways and expects each refused for its reason: a dropped gfx declaration, a module named `vehicle2`, an import followed by a comment, an import split over lines, `import cmath2 from "./pkgs/cmath2";`, physics pinned to `v5`, and `import nowhere;`. `reuse` 6.3.0 is pinned in mise.toml (pipx backend). This worktree's commits ran the hook through `git -c core.hooksPath=.githooks commit`, as core.hooksPath lives in the repo's shared config.
- CI: `.github/workflows/ci.yml` on pull_request and workflow_dispatch builds the pinned Goose and runs `mise run check` and `mise run test` on ubuntu-latest, with actions pinned by commit SHA and DARG_BUILD under $RUNNER_TEMP. After the checks and the headless tests, which need no system packages, it installs toolchain/apt-packages.txt and runs `mise run build`, so a clean runner builds gfx and darg. Run 49702094468 (https://github.com/bvbahr/darg/actions/runs/49702094468) passed at ba479da, before the build step was added. Run 49706323686 (https://github.com/bvbahr/darg/actions/runs/49706323686, dispatched by hand, as pushes to the pull request started none) passed at 2060edf in 4m45s, the windowed build included.
- Docs: PILLARS.md (five pillars, each with its why and the file that holds it), README.md (what darg is; setup, test, check, run) and AGENTS.md (dev-proc, commit trailers, the checks, build paths, bumping Goose; its one earlier line, to adhere to agent-herder.local.toml, is kept).
- Pull request #1 merged as 7d3f0f4 after astra's APPROVE (third round) and the pull_request CI run 49708659304 (https://github.com/bvbahr/darg/actions/runs/49708659304) green at 23abc16: checks, headless tests and windowed build.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision (D-2LJDRO5D63TRDQVI): the Goose compiler is pinned as a git submodule (toolchain/goose) and built without builtin packages by a mise task into a commit-keyed directory under /scratch/$USER/darg, and each package is pinned by full commit hash in the root files' `import name from "...@<commit>"` lines (never a tag). A submodule makes the pin git's own, verifiable fact with no second file to drift; leaving GOOSE_BUILTIN_LIBS off keeps the pins in darg's source, where `mise run pins` can compare them, instead of in src/blessed.txt where a tag can move.
- [x] learning (L-377SYW5ND7IZYQXZ): a repo whose `core.hooksPath` is .githooks never runs the hooks `dp hooks install` writes to .git/hooks; .githooks/commit-msg carries the Work: trailer lint instead.
- [x] learning (L-6LCK7XGZGTJRWDGQ): `goose check` fetches a package but does not build its C, so the checks and the headless tests need no system packages; building the gfx package (windowed `goose run`/`goose build`) needs SDL's dev packages (toolchain/apt-packages.txt), and this host has not got them.
- [x] learning (L-52LCID3GD45M2PME): Goose gotchas met: a `json::Node` cannot be copied, bind it with `.=`; struct literal fields must follow declaration order; `pad` is not usable as a variable name; validators that `exception::throw`, caught once by the loader (`content::load`), give a validation chain with no error plumbing; a `u8[]` struct field is frozen at construction, so a field filled later is `u8[>..]`; `import os;` functions are global, not `os::`.
- [x] decision (D-3AVGS3PLOADD4OHI): darg's world frame is glTF's (+z forward, +y up, metres)
- [x] decision (in D-2LJDRO5D63TRDQVI): each pinned Goose commit is exported once (`git archive`) to DARG_BUILD/goose/<commit>/src and built beside it, shared by every checkout and worktree; the compiler bakes its source's path in for its standard library, so a build from a checkout broke when that checkout was removed.
- [x] learning (in L-52LCID3GD45M2PME): `exception::try`'s Body must be a named (or nested named) function; a block literal in parentheses compiles, but `throw` inside the parser then reports "no enclosing call of handler".
- [x] learning (in L-52LCID3GD45M2PME): `goose check` checks every non-generic function as a root, reachable or not, so a function that throws needs a caller inside a handler somewhere; and a same-name overload set (e.g. a module's `parse` beside json's) leaks into a function value, so content parsers take distinct names.
- [x] learning (L-LFM3TBTZALMDLX5Z): git hooks run with GIT_DIR (and GIT_INDEX_FILE) exported, so any git command a hook runs in another repository (a submodule, a fetched package, dp's sibling-repo decision refs) acts on the committing repository instead; .githooks/pre-commit unsets them first.
- [x] backlog (B-I3ILTVEBYIJMT373): a camera control (orbit or zoom) as view commands, beside the sim's commands; the follow camera takes none yet.
- [x] backlog (dropped: S2's criterion 5 is this smoke test): CI runs the windowed build under Xvfb on lavapipe for a few frames, saving one with `--screenshot` (S2's lavapipe render smoke test in the plan); CI today builds it but does not run it.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 toolchain pinned and built; first `goose run` of a package fetches it into GOOSE_HOME under /scratch
- 2026-12-16 simulation core, input boundary, windowed and headless entry points in
- 2026-12-16 checks, hook, CI workflow and docs in
- 2026-12-16 the compiler builds from its own copy of the pinned source, as a build from a checkout broke when that worktree was removed
- 2026-12-16 the world frame is glTF's, defined once in src/frame.goose: throttle pushes along +z and steer along -x, where the loop had forward as -z
- 2026-12-16 the box is drawn lit at its interpolated pose on a gridded ground, behind a follow camera tuned in content/look.json; rest, moving and turned captured under Xvfb on lavapipe
- 2026-12-16 review (astra, FIX): ten findings, fixed below
- 2026-12-16 concurrent checkouts take turns exporting and building a compiler revision, under a flock beside it
- 2026-12-16 the pin check requires each entry point to declare every blessed package its modules import, with a regression check in `mise run check`
- 2026-12-16 the pre-commit hook checks a copy of what is staged, not the working tree
- 2026-12-16 CI builds the windowed entry point with its system packages, as criterion 1 asks for a clean build on the runner
- 2026-12-16 how far the ambient light leans to the sky's colour is content (light.sky_tint), not a constant in the shader
- 2026-12-16 the tests mutate and simulate their own fixtures (src/tests/fixtures/) and only check that the shipped content loads; step counts come from the step rate; the determinism check compares whole quaternions, and the clamp check pushes keys and gamepad the same way
- 2026-12-16 content refuses a key given twice and a number beyond f32, scalar or vector component, naming the dotted key
- 2026-12-16 the follow camera eases round its subject (bearing, reach along the ground, height) and keeps camera.min_distance from it, so a reversing subject never brings the eye over it, where the view would be NaN
- 2026-12-16 re-review (astra, FIX): the hook trusted unstaged bootstrap files and the import scanner missed valid forms; fixed below
- 2026-12-16 the hook refuses unstaged changes to mise.toml and mise-tasks/toolchain, and a selected compiler that is not the committed pin
- 2026-12-16 the pin check reads imports from the compiler's tokens and refuses any it cannot place, with a regression case for each form it once missed
- 2026-12-16 the min_distance refusal test is named for what it breaks: a closest distance beyond the resting one
- 2026-12-16 main merged in: a pull request that conflicts with main gets no `pull_request` CI run, since GitHub cannot build its merge commit
- 2026-12-16 final review (astra): APPROVE; its nit fixed: the pin check fails when the compiler's lexer fails instead of reading no imports
- 2026-12-16 phase execute → finalize
- 2026-12-16 finalize: merged; harvested D-2LJDRO5D63TRDQVI, D-3AVGS3PLOADD4OHI, five learnings and B-I3ILTVEBYIJMT373
