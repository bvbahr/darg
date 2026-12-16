---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The scripts under tools/ that people and CI run are mise file tasks in mise-tasks/, and the README and hooks name them
  - pomar comes from mise (its github backend lists github:bbodi/pomarlang 0.1.0) at the pinned release, in place of toolchain/pomar.pin and tools/fetch
  - mise.lock holds each tool's version and checksum, and CI installs from it
  - AGENTS.md, the hooks and CI run the checks through the mise tasks; tools/test-hooks and tools/test-check-imports (or their tasks) pass; CI green
  - astra reviewed it; a five-dimension learning
---

# task/mise-tasks

## Purpose
Run the pomar line's tasks and get its tools through mise, as the Goose line does, so setup reads the same on every line and every tool arrives pinned and checked

## Scope
In: mise.toml and mise.lock (pomar, reuse through pipx and uv); the scripts people, hooks and CI run, as tasks in mise-tasks/; the hooks, CI, AGENTS.md, README and the comments that name a script
Out: a bump of any pin; the apt packages (mise-tasks/install-packages stays apt); the Goose and C3 lines

## Context & constraints
The tasks keep their behaviour; what moved only changed how it finds its checkout (the task file's own place) and its folders (mise's [env]). The hooks check a copy of each commit with the tools that copy pins: mise trusts only configuration it is told to, so run_checks trusts the copy for that run, installs its pins locked and runs the check there (D-QZUZ7H7AS4HEFF4P). tools/ keeps what tasks call and nothing people run: tools/check-imports.py (the import reader), tools/fetch (the download cache's verified fetch, for the vehicle sources), tools/frames-to-media and tools/contact-sheet (a capture's image helpers), tools/fixtures and tools/skelly-golden.

### Origin
Promoted from backlog: B-IMXVNWF3P3Y4A5QS Move the pomar line's tasks and tools to mise

### Why
The owner wants mise as the one manager of tasks and tools on all three lines (2026-12-16), so a lane's setup reads the same everywhere and every tool arrives at a pinned, checked version. The Goose line already runs its tasks as mise file tasks; the pomar line runs its own scripts under tools/ and fetches pomar by hand.

### Done-when
- The scripts under tools/ that people and CI run are mise file tasks in mise-tasks/, and the README and hooks name them
- pomar comes from mise (its github backend lists github:bbodi/pomarlang 0.1.0) at the pinned release, in place of toolchain/pomar.pin and tools/fetch
- mise.lock holds each tool's version and checksum, and CI installs from it

### Notes
The pin's policy holds unchanged (D-DZYKDUKDU4SMWJHG): a bump is a change of its own. The system packages (tools/install-packages) may stay with apt.


## Next
Finalize: the lead merges the PR and closes the unit

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- mise run check (50 s), test (867 passed), box3d-test (92 passed), test-check-imports, test-fetch, test-hooks (4m44s, with a new case for a commit from before mise), smoke (6 GL tests passed), capture chase and course-gen (byte-identical to content/course), all through mise; mise install with a fresh MISE_DATA_DIR fetched pomar 0.1.0 from mise.lock's url (linux-x64 checksum sha256:96cd995a... equals the old toolchain/pomar.pin's)
- after merging step-rate (584c7bc), through mise: check, test (912 passed), box3d-test (92), smoke (6), capture, test-env, test-check-imports, test-fetch and test-hooks (with a pin-bump push, per-commit tool-resolution asserts and a scratch-cleanup check) pass; dp check ok

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: mise is the one manager of tasks and tools on the pomar line; pomar comes by checksum, D-DZYKDUKDU4SMWJHG's pin policy unchanged → D-LGNLMR4UCZJ6ZWNQ
- [x] decision: each commit is checked with the tools its own pins name (the hook trusts the copy for one run, installs it locked, checks in it) → D-QZUZ7H7AS4HEFF4P
- [x] decision: tools/ keeps only the helpers tasks call → D-7BWXSTCG3NK75632
- [x] learning: the five dimensions of the move to mise → L-BZG5UDN7Z36VZ4EC
- [x] learning: lockfile alone does not enforce the lock; a locked pipx tool needs a pinned python; reuse needs charset-normalizer in the CI image → L-AC3YKILBAV2KOJ5J
- [x] learning: a pinned python shadows the system python3 (capture's Pillow helpers name /usr/bin/python3) → in L-BZG5UDN7Z36VZ4EC
- [x] backlog: out/darg keyed by checkout, as the C3 line has → B-FCJCCRQTCFOJVY6R
- [x] process: dropped; CI could not be run here, the lead proved it after the push (it found the reuse encoding failure, now L-AC3YKILBAV2KOJ5J)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 mise.toml, mise.lock, tasks, hooks, CI, docs done; all tasks proved locally
- 2026-12-16 Review round: lock enforced by mise install --locked in CI (a deleted checksum fails it, an unlocked install rewrites the lock); tools/darg-env makes TMPDIR and the cache folder and refuses a relative or in-checkout DARG_BUILD; token scoped to the install step; reuse installed with its charset-normalizer extra (python pinned for locked pipx); fallback test runs the real scripts of 5898ec1; python3-venv kept for that fallback
- 2026-12-16 Round 3: capture's Pillow helpers run on /usr/bin/python3 (mise's pinned python has none); darg-env compares resolved paths and stops when the folders cannot be made; each hook snapshot is trusted for its own run and installs its own pins locked, so a branch that bumps a pin pushes in one go; pomar 0.1.1 bump (B-YX7AWWBBVSEKOG4J) is such a branch
- 2026-12-16 phase execute → finalize
- 2026-12-16 astra round 5: ready after two wording fixes in the records (hooks enforce the lock too; a hook run removes its scratch, not the tool cache), made by the lead
