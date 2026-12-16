---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - mise.toml pins github:bbodi/pomarlang 0.1.1 and mise.lock holds its checksums, matching the release's SHA256SUMS.txt
  - check, test, smoke and box3d-test pass through mise at 0.1.1, with test and build times before and after recorded in Evidence
  - the TMPDIR that mise sets exists before pomar runs, or the bump fails loudly
  - CI green
  - astra's review passes and the five-dimension learning is recorded
---

# task/pomar-0-1-1

## Purpose
Move the pomar pin to 0.1.1 as a change of its own, with the suite green and the speed-up measured

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-YX7AWWBBVSEKOG4J Bump pomar to 0.1.1

### Why
pomar 0.1.1 is out (2026-12-16): faster native builds (prebuilt BearSSL and GL loader objects, C sources compiled beside codegen, cheaper module loading, mold threads on debug builds), a newer Tinygen behind `--release`, builds that stop before linking when a codegen thread fails, and the CLI honouring TMPDIR (an error when an explicit TMPDIR is unusable). The pin moves only as a change of its own with the suite green (D-DZYKDUKDU4SMWJHG), and after mise-tasks (U-MBCP2LMSPIT4BSPG) merges, so the bump is one line in mise.toml and the lock.

### Done-when
- mise.toml pins github:bbodi/pomarlang 0.1.1 and mise.lock holds its checksums, matching the release's SHA256SUMS.txt
- check, test, smoke and box3d-test pass through mise at 0.1.1, with test and build times before and after recorded in Evidence
- the TMPDIR that mise sets exists before pomar runs, or the bump fails loudly
- CI green

### Notes
Release notes: https://github.com/bbodi/pomarlang/releases/tag/v0.1.1. No syntax or command changes are announced.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
