---
status: accepted
date: 2026-12-16
read_if:
  - binding Box3D callbacks or contact filters
  - designing wheel contact
refs:
  - .work/milestone/U-VZCXZTHN4IJ3PDPF-physics-and-vehicles/PLAN.md
---

# D-PV3AU6XJN4FGTJT5 Box3D contact filters and pre-solve callbacks stay unused in milestone 1

## Context
C3 can hand Box3D its contact filters and pre-solve callbacks, which the Goose binding cannot reach and the pomar line leaves unused; D-NX224MMW3L42D7YP left the policy to the owner.

## Decision
The C3 line leaves them unused in milestone 1; the friction-mixing callback is not one of them and is B's to settle.

## Why
The owner's call (sheet c3-m1-calls, contact-callbacks, 2026-12-16): milestone 1 compares the languages on the same physics, and a mechanism one line uses and the others cannot would make the comparison one of mechanisms. What they could buy is a question of its own, for all three lines.

## Consequences
W and S5 design wheel contact without them. The spike across the three lines is backlog.
