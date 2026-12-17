---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - Each fixture arena is derived from its measured peak, with a written margin (P7 of the w-on-4x4 plan).
  - every arena changed is measured (peak recorded in Evidence) and a mutation that grows past the new cap fails the test, not the build
---

# task/fixture-arenas-to-peaks

## Purpose
A cap far above a run's peak cannot catch a growth defect. Each fixture and test arena of the box car's rows and the 4x4's W rows is sized from its measured peak and a written margin, the rule in one place (`sim/arena_fixture.pmr`).

## Scope
In: the arenas of src/sim/*_fixture.pmr, the box car's tests (src/sim/wheel_*_test.pmr, box_car_fixture_test.pmr) and the 4x4's W tests (src/assets/classic_w_*_test.pmr, classic_theory_test.pmr).
Out: arenas of other rows (classic_rig_test, step_rate_test, classic_cornering_test, classic_world_test, session, pack, pilot, game and the like), src/sim/paving.pmr, and the P7 rule itself (this unit sizes in advance from the peak, which P7's first sentence forbids for a 4x4 run that fits; the owner's brief for this unit asked for it).

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-UIUXQCFZDPODDQW6 Shrink the fixture arenas to their measured peaks

### Why
The brake fixtures' arenas are 64 MB and 128 MB, but their peaks stay under 1 MB (the largest is 713 KB). Each test reserves far more than it uses, and a cap far above the peak cannot catch a growth defect.

### Done-when
- Each fixture arena is derived from its measured peak, with a written margin (P7 of the w-on-4x4 plan).

### Notes
- The peaks were measured in w-brake-4x4 (U-IK67D4DVUIO4LGVW).
- Measure the other fixtures before resizing them.


## Next
The sizes are in and proven. What is left is the lead's review and the finalize: promote the Harvest, then close.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### The rule
`arena_fixture::room_over(peak)`: the peak and a quarter of it, rounded up to a 4096-byte page. The quarter is D-E6FINCXVTIV2VRQN's; the runs are deterministic, and the peak was equal in a debug and a release build (every row below, read in both), so the quarter is room for an intended change, not for noise. The arena states only its peak, in the constant where it is made.

### What would disprove a cap
Written before the mutation ran. A cap C = room_over(P) is wrong if either
1. a run needs more than C: the test fails on `allocation of N bytes failed: <name> is full` (this is how the measurement was first found short: shape_fixture's 472 248 was read at `finish`, which comes before `record_controls` allocates on; its peak is 1 419 528; and box_car_fixture_test's refusals take 33 776, not the vehicle's 6 472); or
2. it is so far over P that a growth defect of C - P (the margin) plus one page does not fail the test. The margin is P/4 at most one page over, so a growth past a quarter of the peak must fail on the arena (the panic names the arena), not on the build and not silently.
The 4x4's 107 MB cap is disproved the same way: a growth of its margin (26.9 MB) plus a page in the test's own arena must fail.

### How the peaks were read
`mem::print_usage()` (every live arena's cap and peak) was put, in a measurement edit that is not committed (a local WIP commit, then a hard reset; the patches are in /scratch/agent1/darg/U-Y7BYPACDBDZWEMHL/wip), into `scenario_fixture::{finish, record, note, destroy}`, at the end of the box car's own tests and in the theory tests' Oracle read, and each fixture file's arenas were given a distinct cap so a row names its file. `mise run test -- -v` printed them for every test, in a debug build and in a release build; the rows were equal. The first reading, at `finish` alone, was short for shape_fixture (see above), which is why `record`, `note` and `destroy` were added and the box car's tests were read at their ends. Where a peak is a maximum, the table names the test that set it.

### The arenas (bytes; old size, peak, new size = room_over(peak))
| arena | sites | old | peak | new | set by |
|---|---|---|---|---|---|
| axes_fixture | 4 | 8 MB | 34 408 | 45 056 | test_a_positive_steer_command_turns_the_front_wheels_towards_minus_x |
| brake_fixture | 6 | 64 MB, 128 MB | 713 320 | 892 928 | test_the_4x4s_pedal_slows_it_by_its_torque_over_the_effective_mass |
| bump_fixture | 5 | 32 MB, 64 MB | 1 267 700 | 1 585 152 | test_two_diagonal_steps_leave_the_other_wheels_a_share_of_their_load |
| coast_fixture | 1 | 16 MB | 193 624 | 245 760 | test_a_tyres_rolling_resistance_slows_a_coasting_car_by_its_share_of_the_weight |
| drive_fixture | 5 | 32, 64, 256 MB | 1 410 424 | 1 765 376 | test_the_4x4_wheels_spin_follows_the_road_at_a_quarter_of_the_step |
| grip_change_fixture | 2 | 64 MB | 378 648 | 475 136 | test_a_ground_whose_friction_is_switched_mid_corner_gives_the_next_step_the_new_grip |
| landing_fixture | 3 | 16 MB | 503 906 | 630 784 | test_the_4x4_at_240_hz_in_4_sub_steps_is_measured |
| obstacle_fixture | 3 | 16 MB, 32 MB | 440 008 | 552 960 | test_the_box_car_at_8_metres_a_second_neither_climbs_a_step_of_a_quarter_metre_nor_stops_at_it_as_a_known_failure |
| overlap_fixture | 2 | 1 MB | 2 688 | 4 096 | test_a_joint_that_lets_its_bodies_collide_pushes_the_overlap_out |
| rest_fixture | 7 | 16 MB | 627 208 | 786 432 | test_the_4x4_ring_down_at_the_shipped_rate_is_measured |
| shape_fixture | 3 | 16 MB | 1 419 528 | 1 777 664 | test_the_4x4_sphere_coasts_without_loss_or_shake (a first reading of 472 248 was short) |
| stability_fixture, cells_at | 1 | 64 MB | 4 508 216 | 5 636 096 | test_the_4x4_drive_is_stable_at_a_step_of_one_two_hundred_and_fortieth |
| stability_fixture, fine_step_cell | 1 | 64 MB | 18 734 216 | 23 420 928 | test_the_4x4_at_a_step_of_one_millisecond_is_stable_and_does_not_creep |
| stability_fixture, repeats_to_the_bit | 1 | 64 MB | 3 404 200 | 4 255 744 | test_the_4x4_drive_repeats_to_the_bit |
| step_rate_fixture | 2 | 64 MB | 752 008 | 942 080 | test_the_4x4_at_240_hz_in_4_sub_steps_is_measured |
| tilt_fixture | 1 | 16 MB | 96 808 | 122 880 | test_the_4x4_on_a_grippy_bank_tips_where_its_mass_and_track_say_on_each_side |
| tilt_fixture labels | 1 | 1 MB | 1 452 | 4 096 | the same |
| turn_fixture | 3 | 16 MB, 32 MB | 318 424 | 401 408 | test_a_slow_corner_turns_by_the_bicycles_curvature_and_rolls_outward |
| workers_fixture | 1 | 16 MB | 41 376 | 53 248 | test_a_crowd_of_4x4s_agrees_between_one_worker_and_four_to_the_bit |
| box car vehicle (box_car_fixture::VEHICLE_BYTES), src/sim/wheel_*_test | about 45 | 1 MB | 6 472 | 8 192 | every box car test; wheel_drive_test's first builds two: 12 952 held in 2 x 8 192 = 16 384 |
| box_car_fixture_test | 6 | 1 MB | 33 776 | 45 056 | test_a_spec_that_breaks_a_rule_is_refused (22 224 and 9 168 in the other two refusals) |
| the 4x4's load (classic_fixture::W_4X4_BYTES): classic_w_rest_drive, classic_w_brake, classic_w_stability_shape_tilt, classic_theory | about 55 | 160 MB, 256 MB, 128 MB, 256 MB | 107 436 584 (107 428 784 in brake, stability, shape and tilt; 107 434 088 in rest and drive; 107 436 584 in theory) | 134 299 648 | the theory tests |

A fixture file's arenas share one constant where their peaks are within about ten times (the old caps were up to 1 000 times); stability_fixture's three run at 3.4, 4.5 and 18.7 MB, so each has its own. The peaks of a file's smaller sites are therefore under their cap by more than a quarter: 34 408 for axes is the largest of its four.

### Not resized
src/assets/classic_rig_test, step_rate_test, classic_cornering_test, classic_world_test, session_test, pack_test, pilot_test, game_test and their like (rows of other units; most hold the world or the stage, with peaks this unit did not read), and src/sim/paving.pmr, which another task is changing.

### The mutation
A growth defect of the margin and a page, put in after the arena is made, then taken out:
- brake_fixture::brakes_by_the_pedal (cap 892 928, peak 713 320, margin 179 608): `mem::alloc_bytes` of 89 804, half the margin, passed both tests that run it. Of 183 704, the margin and a page, the box car's test failed with `src/sim/scenario_fixture.pmr:369: panic: allocation of 312520 bytes failed: test is full` (the 4x4's test failed the same way in the same run, 0 passed, 2 failed); the build was fine.
- the box car's vehicle arena (cap 8 192, peak 6 472, margin 1 720), in wheel_brake_test: 5 816, the margin and a page, failed with `box_car_fixture.pmr:78: the box car's spec is refused: BadJson(... "JSON does not fit in the allocator")`, which is the arena filling.
- the 4x4's arena (cap 134 299 648; that test's peak 107 428 784, margin 26 870 864), in classic_w_brake_test: a first try of 26 867 160 passed, because it was sized by the theory tests' peak and this test's is 7 800 smaller; with 26 874 960 (the margin of this test's own peak and a page) it failed with `classic_w_brake_test.pmr:23: panic: allocation of 26874960 bytes failed: test is full`.
Each mutation was taken out and the tests it touched passed again.

### Runs
- `mise run test-timing` alone first: 1 passed.
- `mise run check`: passed. `mise run fmt`: no change left.
- `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test`: 1059 passed, 0 failed (the 1057 before and two for `room_over`); `mise run test -- --release`: 1059 passed, 0 failed.
- `mise run box3d-test`: 118 passed.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: a fixture's peak read at `finish` can be short, because a fixture may go on allocating after it (shape_fixture's was 3 times short); read it where the arena last grows, and let the full test run, which enforces the cap, prove it.
- [ ] decision: P7 says nothing is resized in advance and a measured size is only for an arena that fails; this unit sized every fixture arena from its peak and a quarter (arena_fixture::room_over) on the lead's brief. Whether P7's text should now say so.
- [ ] backlog: the arenas this unit left (classic_rig_test, step_rate_test, classic_cornering_test, classic_world_test and the 512 MB to 2 GB session, pack, pilot, game tests) are far over their peaks too, as the 4x4's 107 MB load is in all of them.
- [ ] process: `pomar test` prints nothing of an arena's peak; reading it took a measurement edit across about 20 files. An exit report or a `--memreport` for tests that names the peak of an arena at its end would make the P7 reading one command.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 sized the box car's and the 4x4's W arenas from their peaks and a quarter; mutation and runs in Evidence
