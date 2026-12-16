---
created: 2026-12-16
---

# B-QLGHOC5ZWSHJNP4D Catch a call to an SDL3 function the supported SDL lacks before runtime

## Why
The vendor SDL3 binding declares 70 functions SDL 3.2.10 lacks, and calling one breaks only the link, with no compile-time guard (SDL3/GL spike, U-CW75WD46AEWFTAMM).

## Done-when
- The C3 line states the minimum SDL3 it supports, and a check (the binding's @cname names against `nm -D` of that libSDL3, or a pinned SDL3 in CI) fails a change that calls a function it lacks

## Notes
Belongs with the C3 toolchain and CI slice.
