---
date: 2026-12-17
read_if:
  - you derive a capsule wheel's contact lever or anchor
  - a capsule's lever departs by micrometres from R minus sink
refs:
  - physics/wheel_contact_test.pmr#lift_of
  - physics/box3d/src/convex_manifold.c
---

# L-2PL5WP75C3G7WGAU A capsule wheel's contact point is its axis end less the midpoint depth, so its lever depends on the axle's tilt

## Observation
On a flat face, Box3D's shallow capsule manifold puts its two points at the axis ends, each lowered by the midpoint depth along the normal (hull-face-and-capsule in convex_manifold.c). The lever is therefore R − (sink + x·tilt)/2, where x is the end's offset along the axle. The rig's capsule axle tilts 0.7–7.4 mrad, enough for micrometres in the lever. Box3D's contact recycling keeps the anchors while the relative pose moves less than ten linear slops, so an anchor is as old as that motion allows.

## Why it matters
A lever bound for a capsule that treats it like a sphere (R − sink) misses by the tilt term, and fitting the miss would hide it. Read each end's offset rather than projecting an old anchor onto the current axle. The sphere has no such term. This stops being true if Box3D's capsule manifold changes how it places its points.
