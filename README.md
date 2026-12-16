<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# darg

A vehicle-physics playground in [pomar](https://github.com/bbodi/pomarlang): a heavy 4x4 that should feel weighty and forgiving, driven on a proving ground. This is the pomar line of darg, a prototype that is still choosing its stack; the rules it is held to are in [PILLARS.md](PILLARS.md), and how agents work on it is in [AGENTS.md](AGENTS.md).

Linux only, for now, on Debian 13 or the like.

## Build, run and test

You need `git`, `curl`, `python3` with `venv`, a C compiler, `cmake` and a C++ compiler (for Box3D), SDL3 3.2.10 or later with its headers, and OpenGL 3.3 core or later. Headless runs need Xvfb and Mesa, and captures need Pillow.

```sh
tools/install-packages    # the system packages on Debian 13 (prints the sudo command when you are not root)
git config extensions.worktreeConfig true   # once per clone, so each worktree can run its own hooks
tools/install-hooks       # once per worktree: pre-commit and pre-push run the checks and dp check
tools/check               # type-check with warnings denied, format, licences (the Box3D submodule too), simulation imports
tools/test-check-imports  # the import check against fixtures that try to get round it
tools/test-hooks          # install-hooks and pre-push on a throwaway clone
physics/box3d.sh test     # build Box3D at its pinned revision and run the binding's proof against it
tools/pomar test src      # the headless tests: CPU only, no display, no GPU; they link the Box3D this built
tools/run                 # build and run darg from the checkout
tools/smoke               # build and draw a few frames on a virtual display, as CI does
tools/capture DIR         # a release build driven through a turn headless: stills, a clip and the poses, in DIR
```

Drive with W A S D or the arrow keys, or a gamepad's left stick and triggers; Escape quits. The keys, the axes and how the world looks are content (`content/controls.json`, `content/scene.json`). `darg -help` lists the options for scripted, captured runs.

`tools/pomar` and `tools/reuse` fetch the pinned compiler and the licence linter on first use; `tools/pomar` is the pinned pomar, so use it for any other pomar command (`tools/pomar api std/json`).

Builds, caches and the fetched toolchain go under `/scratch/$USER/darg` when `/scratch` exists, else under `~/.cache/darg`, or under `DARG_BUILD` when that is set; nothing is written into the checkout.

## Layout

- `src/` is the pomar project. `src/sim/` is the fixed-step simulation, `src/content/` loads and validates the content it runs on, `src/input/` turns devices into commands, `src/render/` is the render contract everything is drawn through, `src/stage/` is what S1 draws with it, and `src/main.pmr` is the program and its loop.
- `physics/` binds Box3D, the physics engine the Goose line also uses, to pomar through `extern`, with no C adapter: `box3d.pmr` is the binding and `binding_test.pmr` its proof. Box3D itself is the submodule `physics/box3d`, pinned at the revision of the Goose line; `git clone --recurse-submodules`, or `git submodule update --init`, fetches it, and `physics/box3d.sh` builds it. Only `src/sim/` may import it, by the one path `toolchain/sim-physics.txt` lists (`tools/check-imports`).
- `content/` holds the tuning, the controls and the scene, loaded and validated at start.
- `toolchain/` pins the compiler, the licence linter and the system packages.
- `tools/` holds the scripts the hooks, CI and developers all run; `.githooks/` and `.github/workflows/` call them.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
