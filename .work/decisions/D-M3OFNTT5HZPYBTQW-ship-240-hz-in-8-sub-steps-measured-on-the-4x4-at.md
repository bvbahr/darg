---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - changing step_hz or sub_steps
  - asking why the world steps at 240 Hz
refs:
  - content/tuning.json
  - content/world_settings.json
  - src/sim/step_rate.pmr#CHOSEN
---

# D-M3OFNTT5HZPYBTQW Ship 240 Hz in 8 sub-steps

## Context
The 4x4 sank 66 mm into the road at 60 Hz in 4 sub-steps and drifted 6 m in a straight run. DESIGN's gates (road drop, ridge lean, drift, landing sink, step cost) had to choose the rate, not a hunch.

## Decision
Ship step_hz 240 with 8 sub-steps, set together in content.

## Why
Measured on the 4x4 at zero rolling resistance, 60/4, 120/4 and 240/4 each fail the road-drop or the drift gate. Only 240/8 holds every gate, at a step cost near 0.42 ms p95 against the 1 ms budget. A lower rate that passed would have been preferred; none does.

## Consequences
The step rate is a product of step_hz and sub_steps and the two move together. S3's checks run at 240/8 with 60/4 kept as the control. Changing either needs the gates re-measured.
