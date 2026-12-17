---
status: accepted
date: 2026-12-17
read_if:
  - merging PRs into pomar
  - deciding whether a PR needs a CI rerun
refs:
  - .github/workflows/pomar.yml
---

# D-EJZGPXMD3JEAOWHY Independent ready PRs into pomar merge as a batch behind one full CI run on their combined tree

## Context
Each PR into pomar was merged only after a CI run on its merge with pomar's latest code. One merge sent every other open PR through a fresh run of 11 to 16 minutes, so most of a ready PR's time went on waiting for CI.

## Decision
- **One run per batch.** Independent PRs that are ready to merge go in as a batch, gated by one full run of the pomar workflow on the combined tree. That run is on a temporary integration PR, built from a frozen pomar base and the PRs' exact heads merged in a fixed order. It replaces a CI rerun for each PR.
- **Merging.** The PRs are merged in the tested order. Each result is checked against the tested prefix. The batch stops and is rebuilt if a head, the code on pomar or a merge result changes, or if a merge fails.
- **Who is batched.**
  - A PR goes in only if its changed paths share nothing with the rest of the batch outside `.work/`, counting additions, deletions, both sides of a rename and gitlinks. It must also have no known producer or consumer link to another PR in the batch.
  - Changes to toolchain or dependency pins, lockfiles, build tasks, checks, hooks, CI, `.gitmodules` or the Box3D gitlink always run alone against current pomar.
  - A change that touches only `.work/` never calls for a rerun.
- **Recording.** Each unit records the batch's evidence after landing, on pomar, so that nothing is pushed to a green PR.

## Why
A run per PR tested each change against the others one at a time, and most of its cost was the wait. One clean, pinned run on the exact combined tree keeps the same meaning of green as a CI run on any single PR. A weaker local run would let a host's untracked files, caches and libraries hide a failure. The path rule and the always-alone list keep a separate run wherever two changes can interfere in ways the combined tree might not show. Slice drivable-4x4 met that risk, with PRs #48 and #49.

## Consequences
- The trees in between, after each merge, are not tested on their own: only the final combined tree is.
- Timing assertions belong in a separately invoked, required run on a host fit for them (B-EF33ZKM2EDQXWSMW). When the host is contended, that run is rescheduled, not waived.
- Branch protection on pomar must allow the merge sequence.
