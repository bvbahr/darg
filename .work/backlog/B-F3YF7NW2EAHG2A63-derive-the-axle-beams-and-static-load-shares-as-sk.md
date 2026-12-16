---
created: 2026-12-16
---

# B-F3YF7NW2EAHG2A63 Derive the axle beams and static load shares as skelly's suspensionOf does

## Why
S4's solid axles need their beams (skelly's `suspensionOf`: pivot, twist share) and the static load on each wheel. S2 reads the suspension ratings from skelly's part blocks but derives neither.

## Done-when
- The typed vehicle derives each axle's beam and each wheel's static load share as skelly's `suspensionOf` does, golden-tested at the pin

## Notes
TODO
