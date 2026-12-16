---
status: accepted
date: 2026-12-16
read_if:
  - changing how a launch is measured
refs:
  - src/sim/step_rate_fixture.pmr#Launched
---

# D-5PTXP67D6PVU3I5H One single-ground launch fixture for the rig's test and the step-rate gate

## Context
The rig measured 2.07 mm where the gate measured 2.12 mm for the same launch: the rig had two coincident ground slabs and started at z = -20.

## Decision
One launch fixture on a single ground serves both the rig's test and the gate.

## Why
Two fixtures that mean the same launch drift apart; one fixture makes the figures equal by construction, so the bound is stated once.

## Consequences
A change to the launch is made in one place and moves both the rig and the gate.
