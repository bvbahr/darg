---
created: 2026-12-16
---

# B-5OBP6ABKE24XUF6S S5a: investigate and answer the owner's off-centre drift question

## Why
The owner asked (sheet s4-feel): "how can we make it so that it doesn't drift because of a slight off center center of mass?" It is not answered yet.

## Done-when
- The owner has an answer with its measurements, and chooses what to do

## Notes
Measured in S4 (the 4x4 keeps skelly's centre of mass, D-DU42U7DAXOV6LMZ7):
- Skelly's centre of mass is 0.02455 m right of the midline.
- Under full throttle for 9 s the heading creeps right in every solver sub-step, and the creep shrinks faster than the sub-step. Heading after 9 s by sub-step length: 1/240 s 4.9 degrees (0.0023 a sub-step), 1/960 s 0.96 (0.00011), 1/1920 s 0.22 (0.000013); 60 Hz in 16 sub-steps 0.50.
- The same car centred on the midline, its load shares worked again: 0.008 degrees.
- The game (1/240 s in 8 sub-steps, a 1/1920 s sub-step) drifts 0.22 degrees, 0.21 m.
