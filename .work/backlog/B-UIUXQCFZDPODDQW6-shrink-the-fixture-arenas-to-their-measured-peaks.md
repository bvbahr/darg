---
created: 2026-12-17
---

# B-UIUXQCFZDPODDQW6 Shrink the fixture arenas to their measured peaks

## Why
The brake fixtures' arenas are 64 MB and 128 MB, but their peaks stay under 1 MB (the largest is 713 KB). Each test reserves far more than it uses, and a cap far above the peak cannot catch a growth defect.

## Done-when
- Each fixture arena is derived from its measured peak, with a written margin (P7 of the w-on-4x4 plan).

## Notes
- The peaks were measured in w-brake-4x4 (U-IK67D4DVUIO4LGVW).
- Measure the other fixtures before resizing them.
