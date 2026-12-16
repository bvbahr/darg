---
phase: execute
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
The tasks keep their behaviour; what moved only changed how it finds its checkout (the task file's own place) and its folders (mise's [env]). The hooks check a copy of what is committed with the checkout's mise, since mise trusts only the checkout's configuration. tools/ keeps what tasks call and nothing people run: tools/check-imports.py (the import reader), tools/fetch (the download cache's verified fetch, for the vehicle sources), tools/frames-to-media and tools/contact-sheet (a capture's image helpers), tools/fixtures and tools/skelly-golden.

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
Reviewed by astra, then the lead pushes and proves CI

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- mise run check (50 s), test (867 passed), box3d-test (92 passed), test-check-imports, test-fetch, test-hooks (4m44s, with a new case for a commit from before mise), smoke (6 GL tests passed), capture chase and course-gen (byte-identical to content/course), all through mise; mise install with a fresh MISE_DATA_DIR fetched pomar 0.1.0 from mise.lock's url (linux-x64 checksum sha256:96cd995a... equals the old toolchain/pomar.pin's)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: mise is the one manager of tasks and tools on the pomar line, as on the Goose and C3 lines; pomar comes from its github backend at 0.1.0 with a checksum in mise.lock, replacing toolchain/pomar.pin and tools/pomar; D-DZYKDUKDU4SMWJHG's policy (pinned, bumped on purpose with the suite green) stands unchanged and is not superseded; refs: mise.toml, mise.lock
- [ ] decision: tools/ keeps only what tasks call (the import check's reader, tools/fetch for the vehicle sources, a capture's image helpers, fixtures); every script people, hooks or CI run is a task in mise-tasks/; physics/box3d.sh became the tasks box3d and box3d-test; refs: mise-tasks/
- [ ] learning: five dimensions of the move to mise. Toolchain: mise's github backend takes the linux-x64 pomar asset by itself and its lock checksum is the old pin's sha256, so mise.lock replaced pomar.pin and the hand-rolled fetch, unpack and version check; the pipx lock (.mise/locks) replaced toolchain/reuse.lock and python3-venv. Friction: a hook cannot use mise inside a snapshot copy (mise trusts only the checkout), so the hooks run `mise x` in the checkout and cd into the copy; tasks find their checkout from their own file, not the current directory; a pre-push of commits from before the move needs the old tools/check, so run_checks falls back to it. FFI: none touched. Correctness: the same 867 and 92 tests, the same checks; test-hooks gained the before-mise case. Performance: no change in the checks (50 s), mise's start costs a few ms a task; separating pomar from Box3D: pomar comes from mise, Box3D stays a submodule built by the box3d task, each pinned its own way
- [ ] backlog: DARG_OUT keyed by checkout (as the C3 line has) would stop checkouts sharing DARG_BUILD overwriting out/darg; here the build and imports-backstop folders are still keyed by a cksum of the checkout, out/darg is not
- [ ] process: nothing in CI could be run here; the workflow copies the C3 line's mise install and token steps, to be proved by the lead after the push
- [ ] learning: mise's lockfile = true alone does not enforce the lock: an unlocked install records missing checksums and rewrites a stale lock, and the locked setting also refuses the user's global tools, so CI and the setup use mise install --locked, and a locked pipx tool needs a pinned python
- [ ] learning: reuse needs an encoding module (python-magic with libmagic, or charset-normalizer), none ships with it: the extra, locked, replaces an apt package; a hook's snapshot is checked with the checkout's tools, so differing pins are refused
- [ ] learning: a mise-pinned python shadows the system python3 on PATH, so a helper that needs a distro package (Pillow) names /usr/bin/python3; checking a commit with the checkout's tools refuses every pin bump, so each snapshot trusts itself (MISE_TRUSTED_CONFIG_PATHS), takes no global config and runs mise install --locked

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 mise.toml, mise.lock, tasks, hooks, CI, docs done; all tasks proved locally
- 2026-12-16 Review round: lock enforced by mise install --locked in CI (a deleted checksum fails it, an unlocked install rewrites the lock); run_checks refuses a snapshot whose mise.toml, mise.lock or .mise/locks differ from the checkout's; tools/darg-env makes TMPDIR and the cache folder and refuses a relative or in-checkout DARG_BUILD; token scoped to the install step; reuse installed with its charset-normalizer extra (python pinned for locked pipx); fallback test runs the real scripts of 5898ec1; python3-venv kept for that fallback
- 2026-12-16 Round 3: capture's Pillow helpers run on /usr/bin/python3 (mise's pinned python has none); darg-env compares resolved paths and stops when the folders cannot be made; each hook snapshot is trusted for its own run and installs its own pins locked, so a branch that bumps a pin pushes in one go; pomar 0.1.1 bump (B-YX7AWWBBVSEKOG4J) is such a branch
