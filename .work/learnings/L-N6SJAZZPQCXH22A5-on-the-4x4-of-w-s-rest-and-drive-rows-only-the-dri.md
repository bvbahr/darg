---
date: 2026-12-17
read_if:
  - choosing the rate a W rest or drive gate holds at on the 4x4
  - a W2 drift gate fails at 60 Hz
refs:
  - src/assets/classic_w_rest_drive_test.pmr
  - src/sim/step_rate_fixture.pmr
---

# L-N6SJAZZPQCXH22A5 On the 4x4, of W's rest and drive rows only the drift depends on the step rate

## Observation
On the 4x4, every W0 to W2 bound holds at 60 Hz with 4 sub-steps, except the drift. The drift reads 5.84 degrees at 60/4 and 0.265 degrees at the shipped rate.

The centred control takes the 60/4 drift down to 0.0063 degrees. It shifts the centre of mass and the load shares together, so it cannot tell which of the two the solver's sub-step acts on.

The heave ring-down sits on the spring's own frequency (1.96 Hz against 2.0 Hz).

## Why it matters
Only the drift gate needs the game's step. The others can stay gated at 60/4. If a rest or drive row other than the drift starts to depend on the rate, the car or the step has changed.

The control alone does not say what the drift comes of. Separating the centre of mass from the load shares would.
