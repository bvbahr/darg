---
date: 2026-12-16
read_if:
  - you write the evaluation of pomar
  - you judge pomar's cost against another language
refs:
  - toolchain/pomar.pin
---

# L-2YDXHQ7MKJVGSTXM The owner's retrospective on pomar so far: the fast, informative development loop is its big win, and its tradeoffs fit this kind of game

## Observation
On 2026-12-16, after S1, S2, S3 and W0 to W12 had merged and before S4 started, the owner judged that pomar's big strength for darg is its fast, informative development loop, and that the tradeoffs pomar chose fit this type of game well. The lead's reading of the slice learnings agreed: the build-check-test loop runs in seconds or less with errors that mostly name the fix (L-76IBTBK4DWDLS3M5), the Box3D and SDL3 bindings needed no C adapter (L-GZCN7JGA37YTOIWD, L-6NEBALFX6AOT6CNW), and the costs met so far lie in std's gaps and the toolchain's rough edges, not in the language's design (L-TNVEO56YZQGRJ6KT). The judgement precedes S4, so pomar's performance at the shipped step rate and the cost of the driving loop are not yet in it.

## Why it matters
The evaluation of pomar against the Goose line weighs the owner's experience alongside the measured dimensions; this is that experience at the milestone's midpoint, to be checked against S4's evidence.
