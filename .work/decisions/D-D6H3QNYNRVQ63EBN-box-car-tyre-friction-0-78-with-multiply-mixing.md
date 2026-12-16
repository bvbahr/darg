---
status: accepted
date: 2026-12-16
read_if:
  - setting tyre or ground friction
refs:
  - src/tests/fixtures/boxcar.json
  - src/tests/grip_tests.goose
---

# D-D6H3QNYNRVQ63EBN Box car tyre friction 0.78 with multiply mixing

## Context
Box3D mixes two shapes' friction by a rule; the default overstates grip on a low-friction patch.

## Decision
The tyre's friction is 0.78 and its mixing rule MIX_MULTIPLY, so a ground material's friction scales the tyre's directly.

## Why
On a 0.4 patch multiply gives 3.13 m/s² against 3.06 predicted, the default rule 4.84. On that patch the car reaches 0.84 of the patch's limit and 0.75 of plain ground's, without spinning, so a material's number means what it says.

## Consequences
Ground materials are authored as friction ratios against the tyre. S3's surfaces and S5a's grip curve build on it.
