---
date: 2026-12-16
read_if:
  - you read a seam or crossing measurement
  - you change a ramp toe, hill, hump or kerb
refs:
  - src/loader/crossings_test.pmr#test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to
  - src/loader/world_files_test.pmr#test_a_wheel_rolling_between_a_mesh_and_a_hull_beside_it_is_felt
---

# L-E66E7O6X4RVD5J4D Where a box or hull meets another shape at one height, a wheel at 14 m/s strays 9 to 144 mm from the same wheel over a mesh, or is thrown by a launch step of 44 mm

## Observation
A 0.375 m wheel at 14 m/s and 60 Hz, rolled over the 95 crossings of the shipped course (49 ways measured of 190: 132 have a bend in the 9.233 m run, 9 an uneven stretch) and compared with the same wheel over one mesh of the surface's own heights, strays 9.1 to 144.4 mm in the ways where neither wheel leaves the ground. Where the course's wheel is thrown, its rise in the step it leaves in is 44.31 to 44.37 mm over the twin's. On a made course the mesh onto a hull strays 5.0 to 151.5 mm and the hull onto the mesh 59.6 mm (63.4 to 235.4 mm over the phases). The wheel settles 5.1 mm lower on a box or hull than on a mesh (L-SJEBDN3QFM4VTTGN). At `j1_table`, the one way traced, the wheel ends the launch step at 3.14 m/s up and its 44.35 mm rise is 85% of a step at that speed, which is near the sim's contact push-out speed of 3.0 m/s: a hypothesis that the launch is that push-out, not isolated. That the 5.1 mm is the cause is not established either.

## Why it matters
The 4x4 drives these ramps, hills and kerbs next, and a step a wheel feels at a toe would be read as the vehicle's fault. DESIGN section 4's 3 mm seam bound excludes slope transitions, so it is a yardstick here, not a criterion that is failed.
