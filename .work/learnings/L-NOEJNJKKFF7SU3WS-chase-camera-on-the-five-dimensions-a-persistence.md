---
date: 2026-12-16
read_if:
  - you test that state persists across frames
  - you write the evaluation of pomar
refs:
  - src/camera_rig/chase_test.pmr
---

# L-NOEJNJKKFF7SU3WS Chase-camera on the five dimensions: a persistence test must start from a changed state

## Observation
Chase-camera, on the five dimensions. Toolchain: `pomar test` run directly needs the Box3D build (`mise run test` makes it first), and smoke needs the vehicle fetch, before either runs in a fresh worktree. Development friction: module-level helper names in test files (a `close_to`) collide across a package, since pomar's test build shares one namespace per module. FFI: not touched. Correctness: a follow state that holds only the eased heading needs no case for a jump or reset. The mouse and stick senses fall out of the orbit camera's sign convention, with drag reducing yaw and stick adding to it. Review found two gaps the tests had missed. A lens could clip the followed point at the far end of zoom. And the idle-frame tests started from rest, so they could not show that zoom and pitch persist. Performance: not measured; the camera is a few trigonometric calls a frame. Separation from Box3D: the camera is pure and reads only the body's pose.

## Why it matters
A persistence test must start from a changed state: from rest, "nothing changed" and "it was reset" look the same.
