---
created: 2026-12-17
---

# B-3PKTVX3RPHTUDZ3V Audit the rig's remaining f32 window sums (Balance.implied, Balance.thrust) for coherent rounding

## Why
Lever-allowance (U-JOXL3ZSVVH23USHI) found that a window mean summed in f32 drifts the same way each step (L-K7S6T2ID345HCEN2). `Balance.implied` and `Balance.thrust` carry idle-share assertions and are still f32 sums. They have shown no regression, but their bounds were not derived with that drift in mind.

## Done-when
- each sum behind an idle-share assertion is either f64 or compensated, or comes with a derived bound on its rounding that the assertion's tolerance covers

## Notes
Only `implied` and `thrust` are asserted. The torque and the manifold's push are only printed.
