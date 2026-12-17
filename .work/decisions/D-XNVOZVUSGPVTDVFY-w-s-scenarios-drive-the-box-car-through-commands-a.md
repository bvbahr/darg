---
status: accepted
date: 2026-12-17
read_if:
  - you add or port a W scenario or its prediction
refs:
  - src/scenario/fixture.c3#Fixture.commands
  - src/sim/vehicle/car.c3
  - src/scenario/theory.c3
  - src/scenario/harness.c3#Config
  - src/sources_tests/steering_tests.c3#corner_curvature
---

# D-XNVOZVUSGPVTDVFY W's scenarios drive the box car through commands and are judged against theory worked apart from the driver

## Context
W's scenarios carry Goose's gates onto the C3 box car. A scenario that drives the car through a path of its own, or checks against a prediction built from the same code it tests, can pass on a fault it shares with the prediction.

## Decision
Every commanded drive in a W scenario, any torque, brake or steering, goes through one path: S1's command, turned into wheel commands by the fixture (`fixture.commands`, on the constant-drive rig, or `Scenario.driven` through the 4x4's own drivetrain for W6.3). Three kinds of run stand outside it and say so. W0, which tests the wheel seam itself, gives the seam its wheel commands directly. A run with its wheels free (W8's landings, W10's coasts, the bump and obstacle runs) hands the wheels the empty wheel command, as there is no input to translate. A control may change the fixture's output to isolate one cause (W5.2's parallel steering gives the right front wheel the left's angle), and a control that does is only measured, never gated. Other controls change the setup, not the command (W7.2's run with no friction switch, through the fixture; the obstacle run without continuous collision, with its wheels free), and may be gated. Every prediction comes from the theory over the rig and is worked independently of the fixture and of the code it judges: it may take the torque a full command asks as its input, never the fixture's formula, and it works the spring's sag and the mixed friction itself. A gate may also hold a run against another run of a different setup, a control or a finer rate's reference, which is a comparison between runs and not a prediction. A scenario's defaults are the same at every rate, so only the step and the sub-steps differ between rates.

## Why
One path means a drive is judged on the input the simulation takes (D-F3G7J4PTL2L7V7IN) and on one translation of it, so no gated drive passes through a shortcut the others do not share. A control that went through the fixture could not show what its own choice is worth, which is why it may step around it; a command the fixture did not give is no drive the car would make, which is why nothing is gated on that control. The fixture's constant drive is a test substitute for the drivetrain, which is why the predictions must not share its formulas, nor those of the code under test: a prediction that did would carry that fault and still agree with the run. Equal defaults at every rate mean a difference between rates is the step's, not the setup's.

## Consequences
S4 moves these scenarios onto the 4x4 by swapping the fixture behind the seam; the driver and the theory's spec-reading functions are what it replaces or recomputes.
