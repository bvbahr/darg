---
date: 2026-12-16
read_if:
  - reading a wheel's load or contact force from Box3D
  - asserting dynamic wheel loads
refs:
  - physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_rig
  - physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_free_sphere
  - src/sim/wheel.pmr#gather_contacts
  - src/sim/rest_fixture.pmr#load_matches_the_momentum
---

# L-AVTHOATPZEICXE2S A contact point's last-sub-step impulse does not read a rolling wheel's load

## Observation
A manifold point's `normal_impulse` is the last sub-step's. On a wheel that turns fast enough it reads zero because of the anchor. Box3D fixes a point's anchors at the step's start and applies impulses at them, but reads each sub-step's separation with the anchor turned by the body's accumulated turn. A turning wheel therefore lifts the point as the solver reads it (the lever times one less the cosine of the turn, 5 to 82 mm at 15 m/s), while the wheel has not left the ground. Once the solver reads the point above the ground it is speculative. The relax pass can let the wheel approach at the separation over h and take off the impulse, down to zero when that is all it held. In the cases measured, the following sub-steps start from zero. A positive separation alone does not force a zero: sub-step 2 at 60 Hz x 4 reads +1.3 mm and is loaded. At 1 m/s every sub-step of the three settings carries the weight impulse, and no speed threshold is claimed. A sphere turned on the spot about the vertical keeps its weight impulse. `total_normal_impulse` over the step is an estimate: with warm starting a sub-step's applied impulse is the relaxed running impulse, and the total averages the biased iterate with it. It matches the weight within 0.05 % at rest and disagrees with the whole car's momentum by 26 % on a rolling car. A point's friction impulse is likewise the last sub-step's alone, clamped by that sub-step's normal impulse, so it does not read a wheel's friction over the step either. Within a step the hub's sink swings, deepest in the lifted sub-steps (4.6 mm at 60 Hz x 4 and 15 m/s, 0.09 mm at 240 Hz x 8, none on a locked wheel), and in the one step read it returns to its starting value. The relaxed normal impulses of a step's sub-steps sum to the weight's, where `total_normal_impulse` does not (L-5M6LS5S6PYQ2DCRV).

## Why it matters
A dynamic load bound built on it would pass or fail on the measure, not the physics. Dynamic loads are read by the measures D-VYULNJ4BUTLR2Q4U chose instead.
