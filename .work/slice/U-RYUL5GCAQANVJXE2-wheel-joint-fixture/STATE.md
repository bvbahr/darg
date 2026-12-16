---
phase: initialize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - A first PR into c3, merged before any scenario, lets src/sim import the Box3D binding and nothing that reaches a device, a renderer or the filesystem, directly or through the binding, and a negative test per forbidden root fails the boundary checks in `mise run check` and CI
  - Every world darg creates, in the game and in the tests, comes from one constructor that installs the world settings read from content and the owner's tyre friction rule (D-G56RCNKVLOCELJNC), and a test shows a world built by it mixes friction as the product
  - S1's command carries a handbrake from 0 to 1, clamped, idle at 0, with tests, and the simulation keeps taking input only as a command (D-F3G7J4PTL2L7V7IN)
  - A headless test in the C3 test entry and in CI drives a box car on four wheel joints through joint frames, steering, braking, suspension travel, a grip change and a landing from a drop, as scenarios W0 to W12, each with a pass condition
  - Every gate holds as the Gate matrix below states it, at its rate, its threshold unchanged; a measured figure is printed beside its gate and never asserted; a gate the car fails at its threshold goes to the owner with the run
  - Each prediction that depends on the tyre's friction is recomputed under 0.775 and the product rule, with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5), and printed beside the gate it feeds
  - W9 runs the drive with 1 and with 4 workers and compares the results
  - The Goose learnings on Box3D (L-7GPZS5R3EZML2HV3, L-FPJ7IBNPAAUNB2AN, L-4PMAVJAW3V3UP36J, L-ZKHGBSKAS25GP6BY) are each confirmed or contradicted through this line's binding by a named test
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings, any failure that argues for cast-based wheels is stated with its test (D-NX224MMW3L42D7YP), and a five-dimension learning covers the slice for the C3 evaluation
  - Each Goose/pomar divergence DESIGN.md lists has the owner's ruling recorded before the scenario it touches is written (D-5JO7DWGY6YPT64RZ)
---

# slice/wheel-joint-fixture

## Purpose
Find out on this line whether Box3D wheel joints, reached through C3's own binding, give a car that grips, steers, brakes, rides its suspension and lands without blowing up, at the gates the Goose milestone set, before S4's 4x4 depends on them. On the way, deliver the shared pieces wave A waits on: the boundary, the world constructor and the handbrake.

## Scope
In:
- the first PR: the physics import boundary with its negative tests, the world settings in content and one world constructor that installs them and the tyre friction rule, and the handbrake on S1's command;
- the box car fixture, the wheel seam (build, apply, read) the scenarios drive, the harness and its predictions;
- scenarios W0 to W12 at the rates the Gate matrix sets, workers at 1 and 4;
- the learnings and the cast-based switch evidence.

Out:
- the production world's lifetime, poses and interpolation (S3);
- the render contract and the mass test (S2);
- the 4x4, the handbrake's keys and gamepad button, and moving the scenarios onto the 4x4 (S4);
- contact filters and pre-solve callbacks (D-PV3AU6XJN4FGTJT5);
- comparisons with Goose's wrapper and its defaults.

## Context & constraints
- B (U-UR4PEQBYMDFSU67J) supplies the binding, `physics::product_friction` and the tests' step entry. W starts when B is merged into c3.
- The C3 line has no box car. W builds one again: until S4 moves the scenarios onto the 4x4, it is their only regression guard.
- The owner rules each divergence between the Goose and pomar lines and gives no default (D-5JO7DWGY6YPT64RZ). DESIGN.md lists them as questions, and none is decided.
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D). Tests reach that step through one shared entry, and the gates' rates are D-2DG5BJ2GEKOAFV5T's.
- No cornerstone decisions before the milestone closes.

## Gate matrix
As "What parity fixes" in the milestone's PLAN.md states it, held unchanged:

The Goose milestone's acceptance, the W scenarios W0 to W12 with their gates, and the rates D-2DG5BJ2GEKOAFV5T sets for the gates it changed are fixed on this line. No owner default below changes them. That decision's classification, held as it stands:
- W2.1 drift: gated at the game's step (0.5 degrees, 1 m); the 60 Hz run and the centred control measured.
- W3.2: the lag gated at both rates at 0.8 of skelly's pedal (0.2 at 60 Hz, 0.1 at the game's step); the full pedal gated at both rates on what it does (the lighter rear locks, the other three roll).
- W6 lean: the 15 m/s ridge gated at the game's step (30 degrees) and measured at 60 Hz; the small ridge and 6 m/s gated at 60 Hz; the structural checks gated at every rate run.
- W6.1 speed after the small ridge: gated at 60 Hz (0.6 to 1.0); the game's step measured.
- W11.1 wall at 60 Hz: with continuous collision gated as before; without it, gated on the chassis passing the far face by more than 0.1 m and the tyres not.
- W11.2 strip: gated at the game's step (0.8 to 1.05); 60 Hz measured.
- W11.3 step at 60 Hz, continuous collision on and off: gated on its bounded outcomes.
- W7 grip patch: 0.35 in both scenarios.

Every other W gate and every structural assertion stays gated as the Goose scenarios state it. A measured figure is run and reported beside its gate, never asserted. A slice that recomputes a figure recomputes the prediction a gate is compared with, never the gate's threshold; a gate the C3 car fails at its threshold goes to the owner with the run, not to a new bound.

## Next
The owner rules the questions in DESIGN.md's "Owner questions". After B merges, the first PR is planned and built.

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
- 2026-12-16 initialized; designed from the Goose W at 267ec4e^, its tests at d4e4fb3 and pomar's W at d5a9434^
