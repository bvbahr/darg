---
date: 2026-12-17
read_if:
  - judging per-wheel loads or shares in a corner
  - comparing a load transfer with M a h / t
refs:
  - src/assets/classic_cornering_test.pmr
  - src/sim/wheel.pmr#suspension_estimate
---

# L-6S7MUTY6ML7IRGVC The suspension estimate's side transfer in a steady corner reads 5 % under M a h / t on the 4x4, the centre's offset a part of it

## Observation
On the 4x4 at the shipped step (240 Hz, 8 sub-steps), in a steady corner at 3.8 and 5.5 m/s², the suspension estimate's side-to-side load transfer reads about 5 % under M a h / t, and the front axle's part of it equals the springs' roll-stiffness share (0.505). The whole car's centre sits 9 to 13 mm inside the hubs' middle (signed, -13.2 and -9.1 mm), and the weight's moment about that offset takes g c / (a h) off the transfer, which the bare formula leaves out: a contribution of -5.3 and -2.5 points to the miss of -5.2 and -5.1 %. At the larger acceleration it covers only half, and the rest is not explained.

## Why it matters
Whoever judges the estimate in a corner against M a h / t must count the centre's sideways offset as a known term of the miss, not blame the estimate for all of it, and must not take it for the whole explanation. The agreement holds at the shipped sub-step count only; at one sub-step the estimate reads 14 to 17 % under.
