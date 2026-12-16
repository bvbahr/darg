<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# darg

A vehicle-physics playground in [pomar](https://github.com/bbodi/pomarlang): a heavy 4x4 that should feel weighty and forgiving, driven on a proving ground. This is the pomar line of darg, a prototype that is still choosing its stack; the rules it is held to are in [PILLARS.md](PILLARS.md), and how agents work on it is in [AGENTS.md](AGENTS.md).

Linux only, for now, on Debian 13 or the like.

## Build, run and test

You need `git`, `curl`, `python3` with `venv`, a C compiler, and SDL3 3.2.10 or later with its headers.

```sh
tools/install-packages    # the system packages on Debian 13 (prints the sudo command when you are not root)
tools/install-hooks       # once per worktree: pre-commit and pre-push run the checks and dp check
tools/check               # type-check with warnings denied, format, licences, simulation imports
tools/pomar test src      # the headless tests: CPU only, no display, no GPU
tools/run                 # build and run darg from the checkout
```

`tools/pomar` and `tools/reuse` fetch the pinned compiler and the licence linter on first use; `tools/pomar` is the pinned pomar, so use it for any other pomar command (`tools/pomar api std/json`).

Builds, caches and the fetched toolchain go under `/scratch/$USER/darg` when `/scratch` exists, else under `~/.cache/darg`, or under `DARG_BUILD` when that is set; nothing is written into the checkout.

## Layout

- `src/` is the pomar project. `src/sim/` is the fixed-step simulation, `src/content/` loads and validates the content it runs on, `src/input/` turns devices into commands, and `src/main.pmr` is the program.
- `content/` holds the tuning, loaded and validated at start.
- `toolchain/` pins the compiler, the licence linter and the system packages.
- `tools/` holds the scripts the hooks, CI and developers all run; `.githooks/` and `.github/workflows/` call them.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
