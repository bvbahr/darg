---
date: 2026-12-17
read_if:
  - you claim a change adds no new boundary
  - you pave or move a slab that stands on a base
refs:
  - src/sim/paving.pmr#perimeter
  - src/loader/world_files_test.pmr#test_a_wheel_rolls_off_each_curb_of_the_jumps_meshes_as_it_did_before
---

# L-D5ZK4B7H2Y46SZ4H The crossing finder and stands_on see only same-height vertex meetings, so a 20 mm lateral curb to a base under a lane is never inventoried

## Observation
`crossings::crossings` and `probes::abutments` / `stands_on` find only slabs that meet at one height, so the dirt base under every lane, which each approach and landing stands 20 mm above, is never listed as a neighbour: the lateral curbs (8.0 m from the jumps' toes, under the 9.233 m lead) and the table's walls onto the base were invisible, and `ABUTMENT_COUNT == 0` showed nothing about them. The jump meshes' real perimeter is walked by `paving::perimeter`: 15 curb stretches (the low first part of each ramp side included) and the walls. The curbs are 20 mm, or 20 to 100 mm on the low part of a ramp's side. A ball rolled off one rides 5.0 mm higher on the mesh than on the box before it leaves it (L-SJEBDN3QFM4VTTGN); the test above compares the two balls' paths, and its figures are in the task's Evidence.

## Why it matters
A claim of no new boundary needs the outline walked, not the finder's count; any edge of a slab onto a lower base within a toe's lead is a boundary the finder cannot see.
