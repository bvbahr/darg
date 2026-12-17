---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a test reads the spring's per-step contribution against the momentum on a rolling car across the joint's hertz and the wheel's spin, and the over-read's cause is either shown or the hypothesis of a second spring application in relax is refuted
  - L-RMADK4UZQE2FMWVR is corrected or extended with the finding
---

# task/spring-force

## Purpose
Find what applies a rolling car's wheel-joint spring force beyond the momentum, so a rolling wheel's suspension load can be read or its limits stated

## Scope
In: tests in physics/wheel_contact_test.pmr that read each sub-step's spring impulse against the chassis' momentum, across joint hertz, speed, spin and step settings
Out: any change to Box3D or to the suspension estimate in src/sim/wheel.pmr (what to do with the estimate is the lead's)

## Context & constraints
The chassis point mass is acted on vertically by gravity and the joint only, so the spring's impulse per sub-step is M g h - M dv. Box3D sources are read, never changed.

### Origin
Promoted from backlog: B-DWPES4RXZPP3XLWA Settle what applies the wheel joint's spring force on a rolling car

### Why
The estimate (k x + c rate + wheel weight) reads +28 % over the car's momentum at 15 m/s; the lead needs to know whether the estimate is wrong, or Box3D's spring is applied twice.

### Done-when
- the law of the two passes reproduces every sub-step's measured spring impulse
- the over-read is shown to go with the wheel's turn, not with the second application

### Notes
Vary the joint's hertz and the wheel's spin with the one sub-step control kept as a diagnostic, and read the per-step travel against the relaxed impulse. Tests the hypothesis of a second spring application in relax.


## Next
Lead reviews and merges; then decides what the estimate does on a rolling wheel (a rate term that reads the solve pass's speed is not available to the estimate).

## Evidence
Tests (physics/wheel_contact_test.pmr, `mise run box3d-test`): test_wheel_contact_spring_force_law, _sweep, _settings. box3d-test 103 passed, 0 failed; test 979 passed, 0 failed; check ok.

What would disprove each claim (set before the figures were read):
- "Box3D's spring on a sub-step is the two-pass law I = s^2 I0 - s^2 m (c_solve + b x0) - s m (c_relax + b x1)" (s = 1 - impulseScale, m the reduced mass, b the biasRate; c_solve = relative speed + I0/m + lambda0/m_wheel, c_relax = the travel's change / h): disproved by any sub-step whose measured impulse (from the chassis momentum) differs by more than rounding. Bound: 16 f32 epsilons of the sum of the magnitudes of every term (the travel's rounding at the bodies' heights, over h, included), not a figure taken from a run.
- "the relax pass sees the travel's rate exactly": disproved by a locked-wheel sub-step whose c_solve and c_relax differ beyond the rounding of the speeds they are made of. Locked also disproves "the relax contact pass changes the wheel's speed" if it did.
- "the second application is not the source": disproved if the locked wheel (both applications kept) over-reads beyond DESIGN's 2 % (rest_fixture's SUM_SHARE), or the rolling over-read stays when the solve speed is set to the relax speed.
- "the over-read comes with the turn": disproved if a rolling wheel at 5 m/s (where its relax contact pass changes nothing) over-reads, or a rolling one at 15 m/s does not.

Results: every sub-step of 60x4, 240x1, 240x8, rolling and locked, matches the law (residual < 4e-4 N s on 2 to 33 N s, inside the bound). Locked: c_solve = c_relax = 0 and the relax contact pass changes nothing, every sub-step. Rolling at 15 m/s: c_solve and c_relax differ by up to 1.6 m/s, the relax contact pass changes the wheel's speed by up to 0.74 m/s (a turning wheel lifts the contact anchor, L-AVTHOATPZEICXE2S). Over-read of the estimate at 240x1, 15 m/s: 1 Hz +19.0 %, 2 Hz +52.1 %, 4 Hz +130 %; locked and 5 m/s: 0.00 %. With the solve speed set to the relax speed (both applications kept) the over-read is 0.01, 0.03, 0.12 % and the window's difference from the estimate equals its closed form to rounding. On the 2 Hz, 15 m/s rig the settings of L-RMADK4UZQE2FMWVR read +284 (60x1), +30.2 (60x4), +11.9 (60x8), +36.8 (120x2), +52.1 (240x1), +2.4 (240x4), +0.48 % (240x8); the car read +266, +28, +11, +34, -, +2.2 and -.

Mutations (each put in alone, the intended assertion failed, then removed):
- left the spring's warm start out of c_solve: _law fails at 60 Hz, 4 sub-steps, sub-step 1: law -18.634 N s, momentum -19.706 N s, rounding allows 0.012.
- gave the matched control the solve speed (not the relax speed): _sweep fails on the closed-form identity at 1 Hz, 15 m/s: -1474.7 N s against -7e-5.
- left the locked rig unlocked: _law fails on the locked mismatch (solve -0.675 m/s, relax 0.783 m/s), _sweep (locked at 15 m/s 19.0 % over) and _settings (60x1 locked 284 % over).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: corrects L-RMADK4UZQE2FMWVR. The hypothesis of a second spring application in relax is refuted: the relax pass sees exactly the travel's rate (Box3D integrates the positions with the speed the relax pass then reads), and a locked wheel has both applications and no over-read. The cause is the solve pass: on a turning wheel the previous sub-step's relax contact pass changed the wheel's speed (the contact anchor lifts, L-AVTHOATPZEICXE2S), so the next solve pass's spring, whose damper has weight s^2, reads a speed (relative speed + spring and contact warm starts) the travel does not show. The estimate's rate term cannot see it, the mean spring impulse falls short of k x h and the equilibrium travel is deeper (80.9 mm against the 62.1 mm sag at 60x4, 15 m/s). The law I = s^2 I0 - s^2 m (c_solve + b x0) - s m (c_relax + b x1) reproduces every sub-step to rounding. At 240x8 the rig over-reads +0.48 %, inside DESIGN's 2 %.
- [ ] learning: five dimensions: correctness (the estimate is right for a wheel that does not turn; what it lacks on a turning one is Box3D's own solve-order, not a double count); development friction (replaying a step by its first k sub-steps, L-XA6NABPWJOD6DP7I, plus the chassis point's momentum, reads each pass without touching Box3D); performance (the over-read falls with sub-steps, not with the step rate alone: 60x8 +11.9 %, 240x8 +0.48 %); FFI and toolchain: nothing new; separating pomar from Box3D: the law lives in the test from Box3D's b3MakeSoft and the pass order, nothing in the sources changed.
- [ ] backlog: decide what the suspension estimate does for a rolling wheel: state the limit (valid under about 2 % at 8 sub-steps at 240 Hz, 15 m/s, 2 Hz body) or read the solve pass's speed (relative speed + warm starts), which the estimate cannot see from the travel.
- [ ] process: the "second application" hypothesis sat in a learning for a sweep without a control that kept it and removed the turn; a locked-wheel rig is a one-line control (spin motor held at 0) and should come with any claim about a spin-dependent effect.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 law test, spin and hertz sweep and settings table written in wheel_contact_test.pmr; hypothesis refuted, cause shown
