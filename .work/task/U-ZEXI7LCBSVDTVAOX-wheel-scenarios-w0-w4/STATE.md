---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - W0 to W4 run as headless pomar tests exactly as W's DESIGN.md states them (joint frames and the warm start; settle, loads, ring-down and sleep; straight acceleration, top speed and traction; braking; the friction rule), on the box car spec through the wheel seam, each pass bound computed from the spec with its reason
  - W1 to W3 run once more on the Goose box car's spec (1785 kg, 35 degree lock, tyre 0.78) as recorded data only, with no pass bounds, their figures set beside the Goose run's in Evidence
  - Every finding is set against the Goose line's run at the same Box3D revision, and each is a Harvest line (learning, decision or backlog)
  - The pull request into pomar is merged after an astra review
---

# task/wheel-scenarios-w0-w4

## Purpose
The wheel joint fixture's first scenarios: they say whether a Box3D wheel joint, driven through one small seam, gives the vehicle the axes, loads, grip and braking the 4x4 needs, before S4 builds on it.

## Scope
In: the spec reader, the box car's spec as one removable file, the suspension derivation, the wheel seam (build, apply, read), the vehicle layer, the scenario harness, and W0 to W4; one run of W1 to W3 on the Goose spec.
Out: W5 to W12; the 4x4's own spec (S4).

## Context & constraints
The import boundary, world settings, friction callback and the binding's wheel joint calls are merged. The scenarios take a car spec as data, so deleting the box car's file removes the car and leaves the seam. A DESIGN bound is not loosened here: a failed one is recorded with its figure and reported.


## Next
W1 to W3 on the box car, then the Goose run.
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
W0 (pomar | Goose, same Box3D pin): slide along x 0.1389 m | 0.139 m; held along y and z 0.0007 m | 0.0007 m; spin kept about z 1.0; car frames the same on y and x; positive steering target turns toward +x (rolling direction x 0.2955 at 0.3 rad); a positive steer command gives -0.440 rad (left wheel) and -0.577 rad (right wheel, 33.0 degrees), the lock's outer and inner. Warm start: steered motor delivers 1.0000 of T/I_w, unsteered 1.958 (Goose 1.98).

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
- 2026-12-16 spec reader, box car and Goose specs, suspension, seam, vehicle layer, harness and W0 written; W0 passes
