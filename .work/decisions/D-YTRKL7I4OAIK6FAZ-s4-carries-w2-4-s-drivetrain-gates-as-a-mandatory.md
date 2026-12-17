---
status: accepted
date: 2026-12-17
read_if:
  - you plan or close S4
  - you look for W2.4's gates
refs:
  - src/sources_tests/drive_tests.c3
---

# D-YTRKL7I4OAIK6FAZ S4 carries W2.4's drivetrain gates as a mandatory gate on the 4x4

## Context
W2.4 gates the 4x4's engine torque curve, its gearbox's changes up and its reverse, and pulling away in first (Goose's drive_tests). The box car has a constant drive and no drivetrain.

## Decision
Owner's ruling 5a (2026-12-16): S4 carries W2.4 with the 4x4's drivetrain, as a mandatory gate. W leaves it uncarried, and the box car's constant drive stands in until S4.

## Why
A drivetrain stand-in on the box car would be built only to be replaced, and the gate would then be judged on a car that is not the 4x4.

## Consequences
S4 cannot close without W2.4's gates passing at their thresholds on the 4x4.
