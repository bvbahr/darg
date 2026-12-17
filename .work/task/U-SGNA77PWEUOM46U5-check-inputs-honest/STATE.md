---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - lead + sonnet worker
created: 2026-12-17
success_criteria:
  - Something other than CI flags a check step that reads an undeclared path, for example a test that runs each step in a tree holding only its declared inputs.
  - The driver removes `DARG_CHECK_SNAPSHOT` from the steps' environment.
  - '`mise-tasks/check-test`''s docstring names all its sections, the hook''s integration test included.'
---

# task/check-inputs-honest

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-A2WFXVKGMKGHVC44 Keep the check tests' declared inputs honest, and stop steps inheriting the snapshot flag

### Why
A step is skipped by the inputs `toolchain/checks.json` declares for it (D-I5EIYVYX2Q25OC55). When a test of the checks comes to read a path nobody declared for it, the hook can skip that test wrongly, and only CI says so. Separately, every step inherits `DARG_CHECK_SNAPSHOT`, so a step that one day runs a nested check in another tree would cache there.

### Done-when
- Something other than CI flags a check step that reads an undeclared path, for example a test that runs each step in a tree holding only its declared inputs.
- The driver removes `DARG_CHECK_SNAPSHOT` from the steps' environment.
- `mise-tasks/check-test`'s docstring names all its sections, the hook's integration test included.

### Notes
Both review findings were low in round 3 of the faster-precommit task (U-ZEKIULMD2EQ2QL3Y).


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Criterion 1: `mise-tasks/check` runs each step except `always` ones under strace, where a pass is to be recorded and in every `DARG_CHECK_FRESH=1` run, and fails one that opens a file its inputs do not name (`.` names all but `.work`). Chosen over running each step in a tree of its declared inputs, which adds a whole run (over 100 s) where tracing adds none; with `--seccomp-bpf` the long steps are no slower than untraced (sim-symbols-test 51 s with `-f -y`, 30 s with `--seccomp-bpf`; vehicle-sources-test 45 s, 33 s). It found two real gaps at once: sdl3-test reads `project.json` and pins-test reads `physics/box3d`; both are now declared. Shown refusing by `mise-tasks/check-test` sections 7 and 8, over a stand-in for strace and, where check-test is not itself traced, over the real strace.
- Criterion 2: the driver runs steps without `DARG_CHECK_SNAPSHOT`; `mise-tasks/check-test` section 4 fails with the removal reverted (a step saw `1`).
- Criterion 3: the docstring of `mise-tasks/check-test` lists its eight sections, the hook test included.
- Gates: `DARG_CHECK_FRESH=1 mise run check` passed (2 min 58 s), `mise run check-test` passed.

## Harvest
- [ ] learning: strace cannot be nested, so the test of the driver, run as a step of it, runs the driver with a stand-in `strace` first on its PATH (no variable names a tracer); a child's first lines in the log can precede its parent's `clone` return (vfork), and a thread's `chdir` can fall between the two halves of another's open, so a path is taken from the file the open returned (`-y`), then the directory the call named, and only last from a tracked directory.
- [ ] backlog: strace shows only opens, so a step that only stats a file and finds it, or lists a directory, is not checked against its inputs; a stat that finds nothing is recorded as absent.
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 check traces each step under strace and refuses an undeclared open; the snapshot flag is dropped from the steps' environment; check-test's docstring names its sections
- 2026-12-17 a symlink anywhere in the tree leaves every step with no key, instead of being followed by the trace; check-test adds a link no input names and retargets it, and every step runs with none recorded; a link under `.work` or under the pinned `physics/box3d` counts too, as the exclusions decide what is hashed and not whether a link counts
- 2026-12-17 mise's own configuration files at the top of the tree are not step inputs for the trace (a host's untracked mise.local.toml); merged origin/c3 and its smoke-test step
- 2026-12-17 the hook passes the names and digests of the checkout's mise configuration files as DARG_MISE_CONFIG, which every key holds, so the exemption of those files from the trace cannot keep a stale pass (PATH came into the key later)
- 2026-12-17 a record of a pass names, with digests, the tools the trace shows the step running and the shared libraries it opened outside the tree, and is reused only while they are unchanged; the copy's own mise configuration is a global input
- 2026-12-17 a step is keyed by everything it read: PATH, the loader's and the interpreters' variables are in the key, the record holds a digest of every regular file read or run outside the tree except what the step made, anything that cannot be digested refuses a record or reuse, and no tracer means no reuse
- 2026-12-17 a record also holds every failed lookup the trace shows outside the tree (run, open, stat, access, readlink) as absent, the permission bits of each file, and what the step made and left (a binary moved into place); only what it made and removed, and what lies in a directory it made, is exempt; an empty record or a path with a NUL does not hold, and the stale words that PATH is not keyed are gone
- 2026-12-17 only what a step made and removed again is exempt, so a binary published by rename into a directory the step made is keyed (the cold cache of `format`); each symbolic link on the way to a file the step named is recorded with its target; a lookup in the tree that found nothing is recorded as absent unless the step's inputs cover the path; NUL in any entry fails closed
