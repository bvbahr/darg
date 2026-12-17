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

`mise run setup` enables `.githooks/pre-commit`, which runs `mise run check` on a copy of what is staged, then `dp check --staged`, and blocks the commit if either fails; an unstaged edit therefore neither hides nor causes a failure. A step that passed before on the same inputs is skipped there (`toolchain/checks.json` names each step's inputs; a commit of only `.work/` records runs two steps), and `DARG_CHECK_FRESH=1` runs them all. CI (`.github/workflows/c3.yml`) runs the same `mise run check` with that set, the headless tests and the windowed build on every pull request into `c3`; it cannot run `dp check`, as dev-proc is not on GitHub's runners. [PILLARS.md](PILLARS.md) lists what each check enforces. Fix what a check reports instead of bypassing it.

Run a C3 command through the tasks (`mise run test`, `mise run build`) or with `--build-dir` and `--output-dir` under `DARG_OUT`: `c3c` without them writes `out/` into the checkout.

## Where things live

- Build output and caches go under `/scratch/$USER/darg` (`DARG_BUILD`), never in the checkout, `/tmp` or `/home`. Scratch for a task goes under `/scratch/$USER/darg/<task>`.
- Tasks run through `mise`; `mise x -- <command>` loads the checkout's environment.
- The simulation never reads a device, a window or the frame clock; input reaches it only as `command::Command` (D-F3G7J4PTL2L7V7IN). New code on either side of that line keeps it there.

## Pins and bumps

A bump of the C3 compiler or of a vendor binding is a change of its own, never folded into feature work, and is made with the suite green; D-73CFM6YJXEGNM6FO holds how each is pinned. A fix to a vendored binding is allowed (D-YD3AIBGP4RRUNQEF), recorded as a learning, and renews the digest with `mise-tasks/pins --record`.
