---
date: 2026-12-17
read_if:
  - reading a contact or a body between sub-steps
  - testing what Box3D's solver does within a step
refs:
  - physics/wheel_contact_test.pmr#step_first
  - physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_replay
---

# L-XA6NABPWJOD6DP7I A sub-step's state is reconstructed by stepping the world with only its first sub-steps

## Observation
Box3D keeps nothing between sub-steps, and the binding needs no new call to see them. From a deterministic replay, step the world with only its first k sub-steps at the whole step's sub-step length, then read the manifold and the bodies. The result is numerical, not exact. Box3D's inverse sub-step length is the count times the step's inverse, so the prefix rounds apart from the whole step by about 1e-7 relative. The angular cap, restitution and continuous collision also run for the prefix's own shorter step. The replay test shows its local sensitivity to the step's time, not a bound on its error.

## Why it matters
It is how pomar reads the solver by its public step rather than by its sources. It holds only where those step-length effects are negligible. In the wheel fixtures that rests on fast rotation being allowed and on zero restitution, neither of them measured, and continuous collision is not ruled out.
