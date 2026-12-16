---
created: 2026-12-16
---

# B-UBFDDGFT2CRZ42RS Show the shipped friction callback on several threads

## Why
The world runs Box3D's workers, and nothing yet shows the shipped friction callback is called from several threads and still gives one answer; the proof covers a copy of the rule.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
The worker proof covers a copy of the rule, not the shipped `mix_friction`. It needs a thread-id read or a probe that the sim's import rules allow. See L-P3Z7CTGBHXITJHEO.
