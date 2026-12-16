---
date: 2026-12-16
read_if:
  - you set a joint's target, limits or frames on a body that may be asleep
refs:
  - physics/box3d.pmr
---

# L-HPUD5ELI44L7FVME A Box3D joint setter does not wake a sleeping body

## Observation
At the pinned Box3D, a joint setter (a steering target, limits, frames) changes the joint but leaves a settled, sleeping body asleep, so the change has no effect until something else wakes it. The velocity setters do wake, which is why the binding marks those as allocating calls.

## Why it matters
A steering or suspension command on a parked vehicle silently does nothing unless the joint's bodies are woken first. It stops being true if a Box3D bump makes the setters wake their bodies.
