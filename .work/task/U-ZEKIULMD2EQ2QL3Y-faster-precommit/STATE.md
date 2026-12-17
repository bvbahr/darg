---
phase: execute
parent: U-ICF7XXGQ3VCBUY5G
owner:
  - claude
created: 2026-12-17
success_criteria:
  - A commit whose staged change touches no C3 source, test, content or tool still runs every check that could fail on it, and the hook finishes well inside 120 s on this host (the time measured and recorded)
  - A staged change to src, content, a test or a task still gets the full check; a test of the hook shows each kind of change selects the checks it must
  - CI's mise run check is unchanged in what it enforces
---

# task/faster-precommit

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-Y2UDTWYPDHOPOYDG Shorten the pre-commit check: it rebuilds the format tool and every vehicle-sources scenario, so a commit takes minutes

### Why
TODO: the need or problem, and who has it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
- W: the whole check outlasts an agent's 120 s tool timeout, so every W commit ran its hook in the background or was grouped


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
Measured with the hook run directly on a staged change, on this host with a warm c3fmt and vehicle-sources cache.
Before, every kind of change ran every step: 113 s for a records-only change. The steps, alone: sim-symbols-test 50 s,
vehicle-sources-test 33 s, sim-symbols 10 s, sdl3 7 s, boundary-test 7 s, pins-test 4 s, sdl3-test 3 s, compile 2.5 s,
the rest under 2 s each.

| Staged change | Hook before | Hook after | Steps that ran |
|---|---|---|---|
| records only (`.work/`) | 113 s | 2.3 s | pins, reuse, `dp check` |
| `src/view` | 113 s | 23 s | the project's checks (compile, format, boundary, sim-symbols, world-routes, unbound, sdl3), pins, reuse |
| `src/physics` | 113 s | 69 s | those, plus sim-symbols-test and unbound-test |
| a task, `toolchain/`, `mise.toml`, `mise.lock` | 113 s | about 2 min (every step) | all, as a record of a pass is keyed by them |

A first run on a host with no record of a pass, and any change to a task, is the 2 min that was the cost of every commit.

- Criterion 1: a records-only change runs pins (reads the submodule checkout's state), reuse (reads every file, `.work/` included) and `dp check`; no other step reads `.work/` (`toolchain/checks.json` excludes it), so none could fail on it. 2.3 s against 113 s.
- Criterion 2: `mise-tasks/check-test` states, for records, a document, the simulation, the view, a test, a new source, content, the target list, the physics binding, the format configuration, a vendored binding, the hook, a task, the driver, a pin, the step list, `mise.toml`, `mise.lock`, the tools' versions, Box3D's revision and an untracked or ignored file, the steps that run, and the driver's own skip, record-only-a-pass, stop-at-failure and fresh behaviour. A change to src, content or a test runs every check of the project; the tests of the checks run when something they read changes (a task, `toolchain/`, the physics binding for the two that copy it, `vendor/` for the two that compile against it), which is what "any check that could fail on a change" asks and less than the whole of `mise run check`.
- Criterion 3: CI's step sets `DARG_CHECK_FRESH=1`, which makes every step run; the steps and their commands are those the old `mise-tasks/check` ran, in the same order (`toolchain/checks.json`).
- `mise run check` on a warm record: 1.5 s; cold: 2 min 38 s, passing.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the check skips a step that passed before on the same inputs, kept under DARG_CACHE and keyed by the content of the files the step names in `toolchain/checks.json`, over choosing steps by the staged paths: the hook cannot be wrong about a path it does not read, a second run of the same tree costs nothing, and CI (`DARG_CHECK_FRESH=1`) is the backstop for a step that reads a file it did not name
- [ ] learning: a mise-task that loads another task with importlib writes a `__pycache__` beside it, which is then a file of the tree; set `sys.dont_write_bytecode` first
- [ ] backlog: the tests of the checks name their inputs by hand (`toolchain/checks.json`); a test that comes to read a path must be added there, and nothing but CI says so

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 measured the hook (113 s for any change); `mise-tasks/check` skips a step that passed on the same inputs, `check-test` shows the selection
