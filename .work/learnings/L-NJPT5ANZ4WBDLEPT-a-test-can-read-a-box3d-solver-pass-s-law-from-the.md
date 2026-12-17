---
date: 2026-12-17
read_if:
  - testing what Box3D's solver applies, without a binding change
refs:
  - physics/wheel_contact_test.pmr#check_traction
---

# L-NJPT5ANZ4WBDLEPT A test can read a Box3D solver pass's law from the public step alone

## Observation
Replaying a rig's first k sub-steps through the public step reads each sub-step's manifold impulses. Those impulses can be closed against the bodies' momentum change over the same sub-step:
- the friction against the change along the road;
- the normal impulse less m g dt against the vertical change.

That closure is an independent check that the replay reads what the solver applied, and it holds within an allowance of rounding. anchor-traction read the friction clamp's law this way, with no change to the binding.

## Why it matters
It is one of the five dimensions on which the pomar line is judged: separating pomar's code from Box3D's. A claim about the solver can rest on darg's own test, behind a check that the reading is faithful, rather than on a reading of Box3D's source alone. The replay rebuilds the rig for every k. That is cheap at present sizes, and a world snapshot in the binding would remove the need.
