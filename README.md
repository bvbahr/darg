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
mise run run       # build and open the window; -- --frames N stops after N frames, -- --screenshot PATH saves the last
```

The first run builds the pinned Goose compiler and its packages, which takes a few minutes; later runs reuse them. The window needs SDL's system packages, which `mise run setup` lists (`toolchain/apt-packages.txt`). `W A S D` or the arrow keys push the box, and so do a gamepad's left stick and triggers.

Builds and caches go under `/scratch/$USER/darg`, or under `DARG_BUILD` when that is set; nothing is written into the checkout. The vehicles are not in the repository: the tests and the programs fetch them first (`mise run vehicle-sources`, about 11 MB), from the skelly-assets release and the skelly commit that `toolchain/vehicle-sources.json` pins. The assets are CC-BY-NC-SA-4.0, not darg's licence, so a build that bundles them carries the credits in the release's manifest.

## Layout

- `src/darg.goose` is the windowed entry point and `src/tests.goose` the headless one.
- `content/` holds the simulation's tuning and the look (camera, light, colours), each loaded and validated at start.
- `toolchain/goose` pins the compiler; each entry point pins its packages by commit; `toolchain/vehicle-sources.json` pins the vehicles by digest.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
