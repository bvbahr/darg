---
status: accepted
date: 2026-12-17
read_if:
  - you add or port a W scenario or its prediction
refs:
  - src/box_car/driver.c3
  - src/box_car/theory.c3
  - src/box_car/harness.c3#Config
---

# D-XNVOZVUSGPVTDVFY W's scenarios drive the box car through commands and are judged against theory worked apart from the driver

## Context
W's scenarios carry Goose's gates onto the C3 box car. A scenario that drives the car through a path of its own, or checks against a prediction built from the same code it tests, can pass on a fault it shares with the prediction.

## Decision
Every W scenario drives the box car through one path: S1's command, turned into wheel commands by the box car's driver, whatever torque or input the scenario needs. Every prediction comes from the theory over the spec and is worked independently of the driver, never from the driver's own formula or a first run. A scenario's defaults are the same at every rate, so only the step and the sub-steps differ between rates.

## Why
One path means a drive is judged on the input the simulation takes (D-F3G7J4PTL2L7V7IN) and on one translation of it, so no scenario passes through a shortcut the others do not share. The driver is a fixture S4 replaces, which is why the predictions must not share its formulas: a prediction that did would carry the driver's fault and still agree with the run. Equal defaults at every rate mean a difference between rates is the step's, not the setup's.

## Consequences
S4 moves these scenarios onto the 4x4 by swapping the fixture behind the seam; the driver and the theory's spec-reading functions are what it replaces or recomputes.
