---
created: 2026-12-17
---

# B-7QS576JDE4AMTM7I Read whether contact recycling adds an anchor lift at slow speeds

## Why
Contact recycling (the world's contact_recycle_distance, 0.05 m) keeps older anchors and rotates only the separation. The last-impulse task did not read it: its rig at 15 m/s moves 0.06 m a step at 240 Hz, over the recycle distance. So whether recycling adds a lift (L-AVTHOATPZEICXE2S) below that speed is open.

## Done-when
- the solver separation of a rolling wheel is read below and above the recycle distance per step, and L-AVTHOATPZEICXE2S says whether recycling changes it

## Notes
From task last-impulse (U-PJKMRK3MJOXJMXHK).
