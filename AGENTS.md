<!--
SPDX-FileCopyrightText: Björn Roberg
SPDX-License-Identifier: EUPL-1.2
-->

# Agent rules for darg

@AGENTS.local.md holds what this host can carry (parallelism among it), untracked.

Work here runs through dev-proc (`.work/`): run `dp status` before changing code, and keep the unit's `STATE.md` current in the same commits as the code it describes. [PILLARS.md](PILLARS.md) holds the rules every change is held to, with the reasons; read it before changing code.

Adhere to `agent-herder.local.toml`, which sets which model codes, plans and reviews.

## Commits

Commit often and coherently, each commit describing the final state of the change and not the journey. Every message ends with one trailer block and no blank line inside it: the `Work:` line that `dp trailers` prints for what is staged, then the `Co-Authored-By:` line of the model that wrote it.

## Checks

`mise run setup` enables the hooks in `.githooks`. A commit is cheap: `pre-commit` runs only `dp check --staged`, which keeps the unit's STATE in the commit with its code, so that history stays coherent. A push is checked: `pre-push` runs `mise run check` on the tip it pushes, so a pushed tip is green; intermediate commits are not guaranteed to build or bisect (D-H53B5GCD4IJBTFJM). While iterating, run `mise run test -- <module>…` for the modules touched; run the full `mise run test` once before handing work to review. A mutation check runs its target module, not the suite. CI runs the full check, the full suite and the windowed build on every pull request, and is the gate; it cannot run `dp check`, as dev-proc is not on GitHub's runners. Fix what a check reports instead of bypassing it.

## Where things live

- Build output and caches go under `/scratch/$USER/darg` (`DARG_BUILD`), never in the checkout, `/tmp` or `/home`. Scratch for a task goes under `/scratch/$USER/darg/<task>`.
- Tasks run through `mise`; `mise x -- <command>` loads the checkout's environment, including the pinned `goose` on `PATH`.
- The simulation never reads a device, a window or the frame clock; input reaches it only as `command::Command` (D-F3G7J4PTL2L7V7IN). New code on either side of that line keeps it there.

## Bumping Goose

A bump of the compiler submodule or a package pin is a change of its own, never folded into feature work, and is made with the suite green (D-23IZ7YJAH4XQ4H5O). Pin a package by its full commit hash, never a tag; `mise run pins` refuses anything else.
