---
status: accepted
date: 2026-12-16
read_if:
  - you build the ground, terrain or world the vehicles drive on
  - you place anything far from the origin
refs:
  - skelly:packages/deadvox/docs/decisions/0009-rapier-f64-build.md
---

# D-DD5YX23AM4W3IDTS Milestone 1 is a proving ground near the origin; world scale waits

## Context
Box3D, built single precision on both lines, keeps positions in 32-bit floats, which lose precision far from the origin. skelly moved to an f64 physics build for its world (skelly:packages/deadvox/docs/decisions/0009-rapier-f64-build.md).

## Decision
Milestone 1 drives on a bounded, hand-built proving ground near the origin: flat, ramps, bumps, kerbs and edges. World scale and precision, heightfields, meshes, editable terrain and voxels wait for milestone 2.

## Why
A repeatable course isolates handling from terrain technology, and staying near the origin keeps precision out of milestone 1 without closing a door.

## Consequences
- The proving ground is built from static boxes and hulls, so every handling test can rebuild it exactly.
- Nothing in milestone 1 may depend on positions far from the origin; the larger world is B-342RHRDAD6QRFWHJ.
