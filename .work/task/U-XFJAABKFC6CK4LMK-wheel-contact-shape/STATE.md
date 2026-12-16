---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - 'a headless measurement loads a wheel on Box3D''s wheel joint (the 4x4''s road wheel radius 0.375 m and its share of the chassis mass, suspension as W''s fixture or the slice''s stated values) and rolls it over flat ground at the 4x4''s speeds, at 60, 120 and 240 Hz, for each candidate contact shape: the 32-side cylinder hull, a capsule along the axle, a sphere, and a rounded hull if the pin supports one'
  - it reports, per shape and rate, the chassis-point vertical excursion and the hub's contact loss (steps with no contact) over a fixed distance, as a table in the task's Evidence, reproducible by one named test command
  - the measurement is a test that asserts nothing it has not measured; the choice of shape is left to W and the owner, with the figures
---

# task/wheel-contact-shape

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-HZ26FXG2CLKK63SO Vehicle wheel contact shape: test a smooth contact proxy against the loaded, constrained wheel before choosing a shape or step rate

### Why
Box3D's cylinder at the pin is a polygonal hull of at most 32 sides with no rounding. In S3's seam spike (PR #19) a 0.375 m drum strayed 121 mm at 60 Hz and 22 mm at 240 Hz over one flat box with no seam, so a faceted wheel may hop where no seam is. Astra judged it a separate vehicle risk: measure it on the real wheel joint (W) or the 4x4 (S2, S4).

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
TODO


## Next
A Sonnet coder measures the candidate wheel contact shapes on a loaded wheel joint (PR into pomar, branch pomar-wheel-contact).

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
