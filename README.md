<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# darg (C3 line)

A vehicle-physics playground: a heavy 4x4 that should feel weighty and forgiving, driven on a proving ground. This is the line that builds it in [C3](https://c3-lang.org), a prototype still being built. The same game is built in other languages on other branches, so the languages can be judged on it: `main` is the Goose line, and `pomar` the pomar line. The C3 port reads the Goose line's code on `main`; none of it is on this branch.

Linux only, for now. The rules the work is held to are in [PILLARS.md](PILLARS.md), and how agents work on it is in [AGENTS.md](AGENTS.md).

## What works today

A window with a GL context shows the classic 4x4 on the proving ground behind a follow camera, driven by a fixed-step simulation that takes only commands. It reads the vehicle's pinned sources from the cache, so `mise run vehicle-sources` comes first and the game runs through `mise run`.

| | Keyboard | Gamepad |
| --- | --- | --- |
| Throttle | W or Up | right trigger |
| Brake, and reverse from rest | S or Down | left trigger |
| Steer | A and D, or Left and Right | left stick |
| Handbrake | Space | south button |
| Put the car back at its start, at rest | R | north button |
| Turn the follow camera round the car | drag with the left mouse button | right stick |
| Zoom the follow camera | mouse wheel | right stick, up and down |
| Put the follow camera back behind | C | right stick's click |
| Fly the free camera, and back | Tab | |
| Read the tuning with its override, the look, the course and the vehicle again and restart the drive, keeping the old one if any is refused | F5 | |
| Show or hide the overlay: the speed, gear and revs, the command, each wheel's contact and travel, the tuning in force and what the last reload said | F1 | |

`--tuning-override FILE` lays a partial tuning over `content/tuning.json` (the scripts' `content/scripts/*.tuning.json` are such files); F5 reads it again. `--overlay` starts with the overlay shown.

`--script FILE` plays a driving script (`content/scripts/corner.json` and `jump.json` ship, each with a `.tuning.json` override that starts the car where it belongs: `--script content/scripts/corner.json --tuning-override content/scripts/corner.tuning.json`). The script is then the only source of commands: the keys, the gamepad, R and F5 do nothing, and the camera, Tab, F1 and Escape still work; the overlay then shows the script's path, its frame and its segment where it showed the last reload. A script's `frame_hz` is an integer, written as one (`60`, not `60.0`). It plays in whole frames of its own `frame_hz`, each segment ending on the frame nearest its time from the start, and runs every step of a frame however many that is. The simulation of a script is the same on every machine; the picture is not promised to be.

### Options

| Option | What it does |
| --- | --- |
| `--content DIR` | Reads the content from `DIR`, not the checkout's `content/`. |
| `--tuning-override FILE` | Lays a partial tuning over `tuning.json`. |
| `--script FILE` | Plays the driving script, as above; not with `--demo`. |
| `--overlay` | Starts with the overlay shown. |
| `--demo` | Drives by itself, for a capture where nobody can hold a key. |
| `--frames N` | Draws `N` frames, then exits. |
| `--screenshot FILE.bmp` | Saves the last frame, which needs `--frames`; `--bare FILE.bmp` also saves it without the car. |
| `--commit ID`, `--tree clean\|dirty`, `--content-tree ID` | The build's identity: what it was built from, as git said it. A fact not given reads `unknown`. `mise run drive` gives them. |

### Which build, which tuning

The game prints the identity of the drive it runs, to standard error, at its start and after each reload that is taken: the commit, whether the tree was clean, content's git tree id, the override's path (`none` for none), the start the drive stands on, and the tuning in force as JSON (the base with the override laid over it). The overlay shows the commit, the tree's state, the content tree and the start. A reload that is refused prints the refusal alone, and the identity stays what it was. A feel note names the commit and the tree, and the tuning that was in force is in that block.

`mise run drive` is how the first drive is made: it asks git (`mise-tasks/build-identity`, which has a test) for the commit, whether anything git sees of the checkout differs from it (a tracked edit, or a file that is neither tracked nor ignored, wherever it lies) and content's tree id, builds the game, and runs it with those and `--overlay`, so that what the drive was made from is printed. What follows `--` goes to the game:

    mise run drive -- --script content/scripts/corner.json --tuning-override content/scripts/corner.tuning.json

## Set up, build, run, test

Debian 13 or alike, with [mise](https://mise.jdx.dev).

- `mise trust` once in a fresh checkout, then `mise run setup` installs the pinned tools (the C3 compiler among them) and enables the pre-commit hook. `mise run install-packages` installs the system packages the window and the checks need (libSDL3 3.2.10, libGL, Mesa, Xvfb; `toolchain/apt-packages.txt`); it refuses to run as anyone but root and prints the `sudo` command to run instead.
- `mise run build` builds the game, `mise run run` builds and runs it (`-- --frames N --screenshot FILE.bmp --demo` for a capture), `mise run drive` builds and runs it with the build's identity (see Options), and `mise run smoke` builds, then draws frames on a virtual display and judges the frame.
- `mise run format` formats `src/` with the pinned c3fmt, which the first run builds (about a minute, needs cmake); `mise run check` runs it in check mode.
- `mise run box3d` builds Box3D from the submodule `physics/box3d` (clone with `--recurse-submodules`, or run `git submodule update --init`); `mise run test` runs it first, then the headless tests: no window, no input, no GPU.
- `mise run check` is what the hook and CI run: typecheck, the format, the boundary, SDL3 and pin checks and the check that Box3D's contact filter and pre-solve callback stay unbound, with their negative tests, the licence lint and the vehicle-sources test.

Everything built goes under `DARG_BUILD` (`/scratch/$USER/darg` by default), never the checkout.

`mise run vehicle-sources` fetches the vehicles, which are not in the repository, from the skelly-assets release and the skelly commit that `toolchain/vehicle-sources.json` pins, each file verified by its digest, into `/scratch/$USER/darg` (or `DARG_BUILD` when set); nothing is written into the checkout. About 11 MB. The assets are CC-BY-NC-SA-4.0, not darg's licence, so a build that bundles them carries the credits in the release's manifest.

## Layout

- `content/` holds the simulation's tuning, the look (camera, light, colours), the course and the driving scripts, as language-free JSON to be loaded and validated at start.
- `src/` holds the C3: `sim` (the simulation and the content loaders; it reaches no device, window or clock), `loop` (the fixed-step stepper), `input` (devices to commands, with the steering assistance), `view` (camera, look, model transform), `app` (the window, the devices, the renderer) and `tests`.
- `vendor/` holds the SDL3 and OpenGL bindings copied from c3lang/vendor, and the Nuklear header (as a release of its own repository) with our C3 binding and build of it, all pinned in `toolchain/vendor.json`.
- `physics/` holds Box3D as a submodule at the Goose line's revision (`physics/box3d`) and the test-only C that states its layout (`physics/probe`); the C3 binding is `src/physics`.
- `toolchain/` pins the vendored bindings (`vendor.json`), Box3D (`box3d.json`), the minimum SDL3's symbols (`sdl3-3.2.10-symbols.txt`), the vehicle sources by digest (`vehicle-sources.json`) and lists the system packages (`apt-packages.txt`).
- `fixtures/` holds language-free reference data from the Goose line's tests: loader inputs and refusals, paving inputs with their expected slabs and tiles, and the golden classic 4x4 that skelly's own code produced.
- `mise-tasks/` holds the tasks: setup, build, run, test, smoke, the checks the pre-commit hook runs, and the vehicle-sources fetch, prune and test.
- `tools/` holds `skelly-golden`, which produces the golden fixture of skelly's classic 4x4 that a port is tested against.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
