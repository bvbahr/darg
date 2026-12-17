---
phase: finalize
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
| records only (`.work/`) | 113 s | 3 s | pins, reuse, `dp check` |
| `src/view` | 113 s | 23 to 41 s (host load) | the project's checks (compile, format, boundary, sim-symbols, world-routes, unbound, sdl3), pins, reuse |
| `src/physics` | 113 s | 69 s | those, plus sim-symbols-test and unbound-test |
| a task, `mise.toml`, `mise.lock` | 113 s | 2 to 3 min | every step |
| `toolchain/` | 113 s | 2 to 3 min | every step but world-routes-test and unbound-test, which read nothing there |

A first run on a host with no record of a pass (3 min 19 s measured), and any change to a task, is the cost every commit had. Only the hook's copy of what is staged skips and records, and only because the hook sets `DARG_CHECK_SNAPSHOT=1` on it (a copy without `.git` is not taken for one): `mise run check` in a working tree runs every step, as an ignored file or an edit during the run would make a recorded pass untrue of the commit.

- Criterion 1: a records-only change runs pins (reads the submodule checkout's state), reuse (reads every file, `.work/` included) and `dp check`; no other step reads `.work/` (`toolchain/checks.json` excludes it), so none could fail on it. 3 s against 113 s.
- Criterion 2: `mise-tasks/check-test` runs the real `.githooks/pre-commit`, driver and step list in commits of a throwaway repository (each step stood in by a script that logs its name) and asserts the steps a staged records-only change, a view change, a physics-binding change, a content change and a task change each run; it also proves the selection `toolchain/checks.json` makes over synthetic trees, with the expected steps written out: for records, a document, the simulation, the view, a test, a new source, content, the target list, the physics binding, the format configuration, a vendored binding, the hook, a task, the driver, a pin under `toolchain/`, the step list, `mise.toml`, `mise.lock`, the tools' versions, Box3D's revision, a mode alone, and a symbolic link (the steps that read its place run and record nothing). It proves too that the key holds the libSDL3 file and every DARG_ override but the host's paths, that a record pruned by another checkout is tolerated, and the driver's own behaviour: skip, record only a pass, stop at a failure, fresh, and no skip or record in a working tree. A change to src, content or a test runs every check of the project and, of the tests of the checks, those that read what changed; that is "any check that could fail on a change", and less than all of `mise run check`.
- Criterion 3: the steps of `toolchain/checks.json` are the 18 commands the old `mise-tasks/check` ran, in its order, plus `check-test`, which is new; CI's step sets `DARG_CHECK_FRESH=1`, which makes every step run. `DARG_CHECK_FRESH=1 mise run check` ran all 19 and passed.


## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision (D-I5EIYVYX2Q25OC55): the check skips a step that passed before on the same inputs, only in the hook's copy of what is staged (a working tree neither skips nor records), kept under DARG_CACHE and keyed by the content and executable bit of the files the step names in `toolchain/checks.json`, the libSDL3 file and the DARG_ overrides, over choosing steps by the staged paths: the hook cannot be wrong about a path it does not read, a second run of the same tree costs nothing, and CI (`DARG_CHECK_FRESH=1`) is the backstop for a step that reads a file it did not name
- [x] learning (L-LZYBCPC5JFDNLZHV): a mise-task that loads another task with importlib writes a `__pycache__` beside it, which is then a file of the tree; set `sys.dont_write_bytecode` first
- [x] backlog (B-A2WFXVKGMKGHVC44): the tests of the checks name their inputs by hand (`toolchain/checks.json`); a test that comes to read a path must be added there, and nothing but CI says so
- [x] backlog (B-A2WFXVKGMKGHVC44): the driver's steps inherit DARG_CHECK_SNAPSHOT, so a step that one day runs a nested check in another tree would cache there; consume the flag before launching steps (review round 3, low)
- [x] process (folded into B-A2WFXVKGMKGHVC44): mise-tasks/check-test's docstring still names three sections and omits the hook integration test (review round 3, low; fix with the next touch)

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 measured the hook (113 s for any change); `mise-tasks/check` skips a step that passed on the same inputs, `check-test` shows the selection
- 2026-12-17 second review of e58f0e4: the hook opts in with DARG_CHECK_SNAPSHOT, the vehicle-sources file's content and a symlinked ancestor are in the key, check-test runs the real hook
- 2026-12-17 review of 98cb613: modes and symbolic links in the key, passes only from the hook's copy, the libSDL3 file and DARG_ overrides in the environment, a prune race tolerated, the evidence reworded
- 2026-12-17 2026-12-17 merged into c3 (#94) after three Astra rounds; full gates on the merge: 453+4 and 107
- 2026-12-17 phase execute → finalize
