---
date: 2026-12-16
read_if:
  - you place a grip patch on a corner's arc
  - you read a window by time after entry
refs:
  - src/sim/grip_change_fixture.pmr#crosses_a_patch
---

# L-UKTXS7QVXCR63GB2 W7's slab as DESIGN lays it is entered before the before window, so the patch is laid where the car is

## Observation
DESIGN's W7 slab (12 m wide from the arc's centre + 6 m) is entered by the box car at about 1.3 s, before the before window begins at 1.5 s, and the car loses speed in the corner, so a patch entered late no longer asks more than its limit (the test `test_a_patch_of_lower_grip_on_the_arc_is_slid_over_at_its_limit_and_left_at_the_roads` prints the speeds and windows). The fixture lays the patch where a plain-ground run has the front axle at 1.75 s (12 m across, 8 m deep), with the ground around it in non-overlapping slabs; the before window then ends before the first patch contact and has all four wheels on ordinary ground.

## Why it matters
A grip-change scenario's windows must be taken from the wheels' contacts and its patch placed by where the car is, not by a time or a fixed offset, or the slide it is meant to show is not on the patch.
