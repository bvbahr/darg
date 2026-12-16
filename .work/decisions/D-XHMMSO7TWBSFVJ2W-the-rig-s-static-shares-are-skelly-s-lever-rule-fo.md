---
status: accepted
date: 2026-12-16
read_if:
  - you change how a corner's share of the weight is derived
  - you consider skelly's whole-build shares
refs:
  - src/sim/rig.pmr#load_shares
  - tools/skelly-golden/classic_4x4.test.ts#restingLoadShares
---

# D-XHMMSO7TWBSFVJ2W The rig's static shares are skelly's lever rule for the chassis centre

## Context
The rig gives each corner a share of the chassis weight so each spring is as stiff as the load it carries. skelly's lever rule computes shares for two centres: the chassis alone and the whole build. S4 DESIGN names the chassis centre; skelly's own contact models use the whole-build centre.

## Decision
The rig's static shares are skelly's lever rule for the chassis centre. The golden fixture records both sets so the choice stays visible and checkable.

## Why
The spring carries only the sprung mass, which is the chassis, so its centre is the one that balances it. Recording both shares keeps a later move to the whole-build centre a data choice, not a rederivation.

## Consequences
Each corner's share matches the golden to 1e-5, and the 4x4 settles level within the 0.02 degree lean bound. If the step-rate or drivetrain work wants skelly's whole-build shares, only the golden field read changes.
