<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# darg

A vehicle-physics playground in [pomar](https://github.com/bbodi/pomarlang): a heavy 4x4 that should feel weighty and forgiving, driven on a proving ground. This is the pomar line of darg, a prototype that is still choosing its stack; the rules it is held to are in [PILLARS.md](PILLARS.md), and how agents work on it is in [AGENTS.md](AGENTS.md).

Linux only, for now, on Debian 13 or the like.

## Build, run and test

You need [mise](https://mise.jdx.dev), which installs the pinned pomar compiler and licence linter (`mise.toml`, with their checksums in `mise.lock`) and runs every task below, plus `git`, `curl`, `python3`, a C compiler, `cmake` and a C++ compiler (for Box3D), SDL3 3.2.10 or later with its headers, and OpenGL 3.3 core or later. Headless runs need Xvfb and Mesa, and captures need Pillow for the system's python3 (python3-pil), since the pinned python mise puts first has none.

```sh
mise trust && tools/project-mise mise install --locked  # first, before any task: trust this checkout, then its pinned tools, refused unless mise.lock checks them, without your global mise tools, settings or env (a checkout-local mise config that relies on them must be self-contained)
mise run install-packages   # the system packages on Debian 13 (prints the sudo command when you are not root)
git submodule update --init # Box3D
git config extensions.worktreeConfig true   # once per clone, so each worktree can run its own hooks
mise run install-hooks      # once per worktree: pre-commit and pre-push run the checks and dp check
mise run fetch-vehicle      # the pinned vehicle sources, which the tests of them and the smoke run need
mise run check              # type-check with warnings denied, format, licences (the Box3D submodule too), simulation imports
mise run test-check-imports # the import check against fixtures that try to get round it
mise run test-hooks         # install-hooks and the hooks on a throwaway clone
mise run test-fetch         # the download cache's checks, against files on disk
mise run box3d-test         # build Box3D at its pinned revision and run the binding's proof against it
mise run test               # the headless tests: CPU only, no display, no GPU; they link the Box3D this builds
mise run test-timing        # the tests whose verdict is wall-clock time or thread scheduling, which test and box3d-test skip: run it alone, nothing else of yours running; arguments after -- go to pomar test (--release)
mise run fmt                # format the sources
mise run run                # build and run darg from the checkout
mise run smoke              # build and draw a few frames on a virtual display, as CI does
mise run capture -- DIR [VIEW…] [-FLAG [VALUE]]… # a release build driven through a turn headless, seen from each -view: stills, a clip, the poses and a contact sheet, in DIR; darg's flags go after the views, except -view, -frames, -frame-hz, -capture and -every, which the task fixes; -throttle and -steer replace its drive
```

`mise tasks` lists them all; arguments for the program a task runs go after `--`.

darg opens on the free camera over the whole course: W A S D move it, E and Q rise and sink, the right mouse button held looks around, the wheel sets its speed, `[` and `]` step through the starts, T follows a moving target and Home goes back. Tab, or a gamepad's back button, switches to the chase camera, where W A S D or the arrow keys, or a gamepad's left stick and triggers, drive, Space or a gamepad's south button is the handbrake, and once more to the orbit camera about the showcased vehicle, which the right mouse button held or the right stick turns and the wheel, W and S or the left stick zoom; Escape quits. The keys, the axes and how the world looks are content (`content/controls.json`, `content/free_camera.json`, `content/chase_camera.json`, `content/orbit_camera.json`, `content/scene.json`, `content/course/`). `darg -help` lists the options for scripted, captured runs.

`mise x -- pomar` is the pinned pomar, so use it for any other pomar command (`mise x -- pomar api std/json`).

Builds, caches and downloads go under `DARG_BUILD`, `/scratch/$USER/darg` unless it is set; nothing is written into the checkout.

## Layout

- `src/` is the pomar project. `src/sim/` is the fixed-step simulation, `src/content/` loads and validates the content it runs on, `src/input/` turns devices into commands, `src/render/` is the render contract everything is drawn through, `src/stage/` is what S1 draws with it, and `src/main.pmr` is the program and its loop.
- `physics/` binds Box3D, the physics engine the Goose line also uses, to pomar through `extern`, with no C adapter: `box3d.pmr` is the binding and `binding_test.pmr` its proof. Box3D itself is the submodule `physics/box3d`, pinned at the revision of the Goose line; `git clone --recurse-submodules`, or `git submodule update --init`, fetches it, and `mise run box3d` builds it. Only `src/sim/` may import it, by the one path `toolchain/sim-physics.txt` lists (`mise run check-imports`).
- `content/` holds the tuning, the controls and the scene, loaded and validated at start.
- `mise.toml` and `mise.lock` pin the compiler and the licence linter; `toolchain/` pins the system packages and what the checks read.
- `mise-tasks/` holds the tasks the hooks, CI and developers all run; `.githooks/` and `.github/workflows/` call them. `tools/` holds what the tasks call: the import check's reader, the download cache's fetch, the image helpers of a capture.
- `.work/` holds the project's plans, decisions and learnings (dev-proc).
