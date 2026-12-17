---
status: accepted
date: 2026-12-17
read_if:
  - changing a W9 margin
  - running W9 on another vehicle
refs:
  - src/sources_tests/stability_tests.c3
---

# D-N6DNEWRL4IYMRWNQ W9's 1/15 s one-sub-step cell keeps Goose's 0.115 m upper-travel margin

## Context
Goose gave W9's 1/15 s, one-sub-step cell a wider upper-travel margin than the other cells' 0.1 m. On the C3 box car that cell peaks at 0.0974 m, so a 0.1 m gate would hold, with 2.6 mm to spare. The milestone's parity rule makes any change to a gate the owner's call (B-WWRWLTCGCXCTTTVN asked it).

## Decision
The owner ruled to keep 0.115 m, through the W close sheet on 2026-12-17.

## Why
The three lines are compared on one gate matrix, and Goose's own run peaked at 0.105 m in that cell, with about 5 mm of spread from shape ordering alone. Tightening the margin to fit the box car would also make the gate brittle on the 4x4, which reruns W9 in S4.

## Consequences
S4 carries 0.115 m for W9 on the 4x4. A tighter margin would need a new owner ruling, not a tuning change.
