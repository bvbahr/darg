<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# darg

A vehicle-physics playground in [Goose](https://github.com/aardappel/goose): a heavy 4x4 that should feel weighty and forgiving, driven on a proving ground. It is a prototype that is still choosing its stack; the rules it is held to are in [PILLARS.md](PILLARS.md), and how agents work on it is in [AGENTS.md](AGENTS.md).

Linux only, for now.

## Build, run and test

You need `git`, `mise`, a C and C++ compiler, and `make`.

```sh
git clone --recurse-submodules <this repository>
mise run setup     # pinned tools, the Goose submodule, the pre-commit hook; lists missing system packages
mise run test      # the headless tests: CPU only, no display, no GPU
mise run check     # typecheck, format check, licence lint, pins: what a pull request must pass
mise run run       # build and drive the 4x4; its options are below
mise run showroom  # build and look the 4x4 over standing still
```

The first run builds the pinned Goose compiler and its packages, which takes a few minutes; later runs reuse them. The window needs SDL's system packages, which `mise run setup` lists (`toolchain/apt-packages.txt`).

### Driving

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Throttle | `W` or `Up` | right trigger |
| Brake, then reverse when stopped | `S` or `Down` | left trigger |
| Steer | `A` `D` or `Left` `Right` | left stick |
| Handbrake | `Space` | South (A) |
| Back to the start | `R` | North (Y) |
| Turn the camera round, zoom | drag with the left button, wheel | right stick |
| Camera back behind | `C` | right stick click |
| Overlay | `F1` | |
| Read the tuning again | `F5` | |
| Free camera, and back | `Tab` | |
| Quit | `Escape` | |

The first connected gamepad drives; pulling it out releases its throttle. A held key steers towards the lock at a rate and reaches less of it the faster the car goes, as `content/tuning.json` sets.

Options after `mise run run --`: `--tuning-override PATH` lays a partial tuning over `content/tuning.json`, refusing any key it does not have, and `F5` reads both again, showing a refusal in the overlay; `--overlay` opens with the overlay shown; `--script PATH` drives by a script of timed commands instead of the devices, in whole frames of a fixed length, so the simulation runs the same every time: the script gives every command it gets, and the driving controls, `R` and `F5` do nothing, while the camera, `F1`, `Tab` and `Escape` still work, as they change only what is shown (a screenshot repeats only if they are left alone); `--frames N` stops after N frames and `--screenshot PATH` saves the last as a PNG. A corner and a jump, each a script with the tuning that sets its start:

```sh
mise run run -- --script content/scripts/corner.json --tuning-override content/scripts/corner.tuning.json --overlay
mise run run -- --script content/scripts/jump.json --tuning-override content/scripts/jump.tuning.json --overlay
```

With no display, `GOOSE_GFX_HEADLESS=1` draws off screen, and `VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json` draws on the CPU with Mesa's lavapipe.

Builds and caches go under `/scratch/$USER/darg`, or under `DARG_BUILD` when that is set; nothing is written into the checkout. The vehicles are not in the repository: the tests and the programs fetch them first (`mise run vehicle-sources`, about 11 MB), from the skelly-assets release and the skelly commit that `toolchain/vehicle-sources.json` pins. The assets are CC-BY-NC-SA-4.0, not darg's licence, so a build that bundles them carries the credits in the release's manifest.

## Layout

- `src/darg.goose` is the game's windowed entry point, `src/showroom.goose` the showroom's, and `src/tests.goose` the headless one.
- `content/` holds the simulation's tuning, the look (camera, light, colours), the course and the driving scripts, each loaded and validated at start.
- `toolchain/goose` pins the compiler; each entry point pins its packages by commit; `toolchain/vehicle-sources.json` pins the vehicles by digest.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
