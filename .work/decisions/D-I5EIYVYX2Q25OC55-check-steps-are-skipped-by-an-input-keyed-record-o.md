---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - changing the pre-commit hook or mise-tasks/check
  - adding a check step or a test of the checks
refs:
  - mise-tasks/check
  - toolchain/checks.json
  - .githooks/pre-commit
---

# D-I5EIYVYX2Q25OC55 Check steps are skipped by an input-keyed record of their last pass, only in the hook's staged copy

## Context
Each commit ran all 18 check steps, which took 113 s even for a change to records alone. That made commits so costly that small, frequent commits stopped.

## Decision
- A step is skipped only when it passed before on the same key. The key covers:
  - the content and executable bit of every file the step names in `toolchain/checks.json`;
  - the libSDL3 that pkg-config names;
  - the `DARG_` overrides, including the content of the vehicle-sources file.
- Only the hook's staged copy skips or records, and only because the hook marks it with `DARG_CHECK_SNAPSHOT=1`.
- A step whose inputs include a symlink, or that lies under a symlinked directory, always runs and records nothing.
- CI sets `DARG_CHECK_FRESH=1` and runs every step.

## Why
- Keying by inputs rather than by staged paths means the hook cannot be wrong about a path it never reads, and a second run of the same tree costs nothing.
- A working tree can hold ignored files and change during a run, so a pass recorded there could be untrue of the commit. The staged copy is fixed, and the explicit flag keeps any other tree without `.git`, such as an export or a tarball, from being taken for it.
- A symlink can lead outside what the key hashes.
- CI is the backstop for a step that reads a file it does not declare.

## Consequences
- A step that reads a path it does not declare can be skipped wrongly until CI catches it.
- A new step, or a test that reads a new path, must be declared in `toolchain/checks.json` (B-A2WFXVKGMKGHVC44).
- `mise run check` in a working tree always runs everything.
