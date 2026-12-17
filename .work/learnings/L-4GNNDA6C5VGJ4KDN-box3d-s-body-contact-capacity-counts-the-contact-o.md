---
date: 2026-12-17
read_if:
  - asserting that two bodies never pair
  - reading b3Body_GetContactCapacity
refs:
  - physics/box3d.pmr
  - src/assets/classic_overlap_test.pmr
---

# L-4GNNDA6C5VGJ4KDN Box3D's body contact capacity counts the contact objects linked at the call

## Observation
`b3Body_GetContactCapacity` returns the body's contact count. That count includes every contact object linked to the body at the time of the call, whether it touches or not and whichever body it pairs with. Box3D calls it conservative. It is not a pairing history.

## Why it matters
A zero proves no contact object exists at that moment. So a filter test can assert that two bodies never pair, but only in a world that holds nothing else for them to pair with, and only if it reads the capacity after the step that would have paired them. The test also needs to read it on every step where a pair could form and then be destroyed. The reading would stop being a proof if Box3D began reusing contact storage without unlinking it, or counted contact objects differently.
