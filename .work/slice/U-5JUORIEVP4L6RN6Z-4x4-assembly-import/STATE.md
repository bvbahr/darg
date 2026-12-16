---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A skelly-assets release is pinned by tag and digest (manifest and every needed pack archive) and fetched into a digest-keyed cache outside the repo
  - A headless test loads the classic 4x4 from its placements through a GLB reader limited to the exporter's subset, and malformed input is refused with a clear error
  - Mass, centre and inertia are aggregated from the placed parts (mirroring handled, spare excluded, wheels separate) and agree with skelly-assets' mass tool within a stated tolerance
  - Wheel radius is derived from the export, and each driving value the export lacks is listed as upstream or darg tuning
  - The assembled 4x4 is drawn in an orbit view, and a software-Vulkan render smoke test runs in CI
---

# slice/4x4-assembly-import

## Purpose
Load skelly-assets' classic 4x4 from a pinned release, assembled from its placements, with mass, centre, inertia and wheel radius derived from the export, and draw it, so S4 can build a drivable body from it.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
Research first, with no Goose code: inspect a real release and write DESIGN.md. Code waits for S1's toolchain.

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
