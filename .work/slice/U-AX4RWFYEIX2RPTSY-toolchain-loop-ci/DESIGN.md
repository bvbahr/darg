# Design

## Problem
The pomar line has no code, no toolchain pin, no checks and no CI. Every later slice needs a reproducible pomar build, a simulation that steps at a fixed rate behind a command boundary (D-F3G7J4PTL2L7V7IN), a headless test entry, and checks that gate every commit and pull request (D-VYHUNOROGJHUMLAJ, D-DZYKDUKDU4SMWJHG). The Goose line's S1 (U-76UT6GGOXOEKRJB3) set the same goals; its code never reached this branch, so nothing is ported, only the goals and the lessons below.

## What pomar v0.1.0 offers (read from ~/devel/pomarlang at the tag)
- `pomar check .` checks every program, module and `_test` file under the folder (type, ownership and lint in one walk); `--deny-warnings` makes a warning fail it. This is the `goose check` equivalent, and with `--deny-warnings` the lint gate.
- `pomar fmt . --check` lists unformatted files and exits 1 when any would change (`src/fmt.c`, `fmt_main`). The `goose format --check` equivalent.
- `pomar test .` runs `fn test_name()` in `x_test.pmr` beside `x.pmr`, one process per module, with a per-test timeout (`--timeout`, default 10 s). This is the headless test entry; it needs no separate entry program.
- `pomar build .` builds a project folder with no build file; programs link with the system `cc`, so the runner needs `build-essential`. `pomar doctor` checks the toolchain.
- Install: the release archive `pomar-0.1.0-linux-x64.tar.gz` (prebuilt `bin/` plus the full source), built against glibc 2.28. `install.sh` takes a local archive. The archive's sha256 is computed by this slice on the downloaded bytes and checked against the release's listed digest.
- `std` has `json`, `os`, `process`, `time`, `vecmath`, `flag`; `vendor/sdl3` and `vendor/gl` are the bindings the spike exercises. `vendor/sdl3` is generated from SDL3 3.4.2 headers and links `SDL3`, which is not installed on this host (no `sdl3.pc`, no `libSDL3` under `/usr/lib/x86_64-linux-gnu`): the spike finds out how to get it, and S1's window step and CI follow what it finds.

## Approach
1. **Pin and fetch.** One pin file (for example `toolchain/pomar`) holds tag, commit and archive digest, and is the only place they are written. A fetch step downloads the archive into a digest-keyed cache (`/scratch/$USER/darg/toolchain/<digest>/` locally, `$RUNNER_TEMP` in CI), verifies the digest before unpacking, and puts its `bin/` on the path for the session. Nothing from the archive lands in the repo. A pomar bump is its own change (D-DZYKDUKDU4SMWJHG).
2. **Layout.** One project folder that `pomar check .`, `pomar fmt .` and `pomar test .` cover whole; content (`content/tuning.json`) outside it. Module names are the coder's; the constraint is that simulation modules sit where the import check below can tell them apart.
3. **Fixed step and commands.** A stepper hands the sim whole steps at the tuned rate and gives the renderer `alpha` for interpolation; the sim keeps the previous and current pose of each body. The sim's input is a plain command struct (throttle, brake, steer and the like, each in a fixed range); bindings turn device readings into commands on the input side, so keyboard and gamepad differ only there. The stand-in primitive is moved by the sim's own integration until Box3D arrives (slice U-EYDT2WWLGYPPFMZW); B and W then put a Box3D world behind the same step.
4. **Frame.** +y up, +z forward, +x to the left of a vehicle heading +z, from the start. The Goose line's S1 wrote "forward is -z" in its command module and S3 and S2 had to flag the conflict; this line starts with the frame S2 (glTF) and S3 use.
5. **Content.** Tuning values (step rate, the stand-in's values, input deadzones) live in validated JSON: every key required, an unknown key an error, the whole file refused with one message naming the key (`tuning: <key> <what>`), never a fallback. The checks live in one shared module that S3's course loader and S4's tuning reuse; the Goose line had to refactor its S1 helpers for S3, so this line starts shared.
6. **Import check.** A small script run by the hook and CI fails when a simulation module imports `vendor/sdl3`, `vendor/gl`, a bindings, device, camera or render module, or reads the clock (`std/time`). `pomar test` then proves the sim runs without them; the script proves it stays that way.
7. **Checks and hook.** A pre-commit hook runs `pomar check . --deny-warnings`, `pomar fmt . --check`, `reuse lint`, the import check and `dp check`, and blocks on failure (the pillars require blocking from S1). How the hook is installed (a tracked script and a one-line install) is the coder's.
8. **CI.** One workflow of the pomar line's own, on pull requests into `pomar` only (D-DZYKDUKDU4SMWJHG: the Goose job does not run here, this one does not run on main). It fetches the pinned toolchain into the runner's temp, runs the same checks as the hook, then `pomar test .`. Action versions pinned by commit SHA. No display, no GPU.
9. **Window, last, after the spike.** SDL3 window and GL context as the spike found them working; a render loop that draws the primitive at the interpolated pose with a perspective camera, through one small contract (transform, mesh, camera) that S2 and S3 draw through. Gamepad through SDL3's gamepad API, keyboard through its key state. If CI can run it, a smoke run under Xvfb with Mesa's software GL draws a few frames and exits 0; else that waits on what the spike shows.
10. **Docs.** PILLARS.md: the five pillars of D-VYHUNOROGJHUMLAJ, each with its reason and the file that enforces it (hook, CI job, import check, content loader). README.md: fetch, build, test, run. AGENTS.md: keep the existing rules, add how to run the checks and where build output goes.

## Alternatives considered
- **Build pomar from source at the tag** (it needs tinygen beside it): rejected for the pin; the release archive is what the owner pinned and carries the same source for reading. Building from source stays possible from the archive.
- **A separate headless entry program** (what the Goose line did): unnecessary; `pomar test` is the headless entry and runs per module.
- **Run the window step before the spike reports:** rejected; the spike exists so nothing is built on SDL3 and GL before they are shown to work (D-L2CXEDKE2I65SMW6).
- **`pomar check` without `--deny-warnings`:** rejected; a warning that does not block is a lint nobody reads, and the pillars want static analysis to gate.

## Risks & open questions
- **SDL3 on the runner and on this host.** Ubuntu's runner image may lack SDL3 3.x; the spike's finding decides between a distro package, a pinned source build cached by digest, or a vendored build. Until then CI runs only the headless parts.
- **`reuse` tool.** It is not part of pomar; pin its version (pipx or a pinned action) so the hook and CI run the same one.
- **Repo access.** On the Goose line `gh` defaulted to another repository here; pass `-R` with darg's repository explicitly, and open pull requests with base `pomar`.
- **pomar churn.** The README warns of breaking std changes before 1.0; the pin holds them off, and each friction met goes into the slice's learning.
