<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# darg (C3 line)

A vehicle-physics playground: a heavy 4x4 that should feel weighty and forgiving, driven on a proving ground. This is the line that builds it in [C3](https://c3-lang.org), a prototype still being built. The same game is built in other languages on other branches, so the languages can be judged on it: `main` is the Goose line, and `pomar` the pomar line. The C3 port reads the Goose line's code on `main`; none of it is on this branch.

Linux only, for now. The rules the work is held to are in [PILLARS.md](PILLARS.md), and how agents work on it is in [AGENTS.md](AGENTS.md).

## What works today

Almost nothing: there is no C3 code yet. The JSON content and the vehicle-sources fetch are what exist; the C3 toolchain, the simulation and the window come as the work in `.work/` opens them.

`mise run vehicle-sources` fetches the vehicles, which are not in the repository, from the skelly-assets release and the skelly commit that `toolchain/vehicle-sources.json` pins, each file verified by its digest, into `/scratch/$USER/darg` (or `DARG_BUILD` when set); nothing is written into the checkout. About 11 MB. The assets are CC-BY-NC-SA-4.0, not darg's licence, so a build that bundles them carries the credits in the release's manifest.

## Layout

- `content/` holds the simulation's tuning, the look (camera, light, colours), the course and the driving scripts, as language-free JSON to be loaded and validated at start.
- `toolchain/` pins the vehicle sources by digest (`vehicle-sources.json`) and lists SDL3's Linux build dependencies, a provisional list until the SDL3 and OpenGL spike settles what a windowed build needs (`apt-packages.txt`).
- `fixtures/` holds language-free reference data from the Goose line's tests: loader inputs and refusals, paving inputs with their expected slabs and tiles, and the golden classic 4x4 that skelly's own code produced.
- `mise-tasks/` holds the tasks: setup, the checks the pre-commit hook runs, and the vehicle-sources fetch, prune and test.
- `tools/` holds `skelly-golden`, which produces the golden fixture of skelly's classic 4x4 that a port is tested against.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
