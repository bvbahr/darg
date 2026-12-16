---
date: 2026-12-16
read_if:
  - you measure performance or size an arena
  - you write the evaluation of pomar
refs:
  - src/content/reader.pmr#read_bytes
  - src/sim/stepper.pmr
---

# L-GADUGIPWCK6PSNKO Performance in S1: pomar's share is not measurable yet; frame cost is Mesa's, and std/json takes about 84 arena bytes per JSON byte

## Observation
- pomar: at S1's size nothing is worth timing beyond the build and test loop; the stepper's spiral guard (8 steps a frame) and determinism are tested, not timed. Nothing per frame allocates outside the frame arena.
- pomar std: parsing the densest JSON (one-digit numbers) took about 84 bytes of arena per byte of document, so the content arena allows 128.
- Mesa llvmpipe under Xvfb, not pomar: a release build captures 576 frames at 1280x720 in about 17 s, most of it reading pixels back and writing PPM.
- pomar and its libraries cannot be told apart yet, since nothing heavy runs per frame.

## Why it matters
Evidence for the evaluation's performance dimension: pomar has to be measured on the physics workload of the next slices. The parse ratio is the one number S1 gives about pomar's own memory use.
