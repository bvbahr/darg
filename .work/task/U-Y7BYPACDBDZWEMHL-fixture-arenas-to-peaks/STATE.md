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
A cap far above a run's peak cannot catch a growth defect. Each fixture and test arena of the box car's rows and the 4x4's W rows is sized from its own measured peak and a written margin, the rule in one place (`sim/arena_fixture.pmr`).

## Scope
In: the arenas of src/sim/*_fixture.pmr, the box car's tests (src/sim/wheel_*_test.pmr, box_car_fixture_test.pmr) and the 4x4's W tests (src/assets/classic_w_*_test.pmr, classic_theory_test.pmr).
Out: arenas of other rows (classic_rig_test, step_rate_test, classic_cornering_test, classic_world_test, session, pack, pilot, game and the like), src/sim/paving.pmr, and the P7 rule itself (this unit sizes in advance from the peak, which P7 forbids for a 4x4 run that fits; the owner's brief for this unit asked for it, see the Harvest decision).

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
`arena_fixture::room_over(peak)`: the peak and a quarter of it, rounded up to a 4096-byte page. The quarter is D-E6FINCXVTIV2VRQN's; the runs are deterministic and the peak is equal in a debug and a release build (the two columns below), so the quarter is room for an intended change, not for noise. A growth of more than a quarter plus the rounding (up to 4095 bytes) fails on the arena. Every arena has the peak of its own run: no two sites share a cap unless their peaks are equal.

### What would disprove a cap
Written before the mutation ran. A cap C = room_over(P) is wrong if either
1. a run needs more than C: the test fails on `allocation of N bytes failed: <name> is full` (this is how the first measurement was found short: shape_fixture's 472 248 was read at `finish`, which comes before `record_controls` allocates on, and its peak is 1 419 528; box_car_fixture_test's refusals take 33 776, not the vehicle's 6 472; the first test of wheel_drive_test builds two vehicles, 12 952, not one); or
2. the P it was derived from is not the peak of that site (a cap shared with a larger neighbour, or a peak read too early): then room_over(P) with no margin and no page, that is P - 1, does not fail the site. So every changed site must fail at `room_over(P) = P - 1`, on its own arena, and pass at `room_over(P) = P`.
A shared cap is what the first version of this unit did and what this check found out (below): the first review measured a launch at 350 times its cap, a torque at 17 and a grip-limited drive at 27.

### How the peaks were read
`mem::print_usage()` (every live arena's cap and peak) was put, in a measurement edit that is not committed (the patches are in /scratch/agent1/darg/U-Y7BYPACDBDZWEMHL/wip), into `scenario_fixture::{finish, record, note, destroy}` and at the end of the box car's own tests and the theory tests' Oracle read. Each site's constant was first given a distinct placeholder peak and `room_over` returned 2^28 + that, so the cap in the printout names the site. `mise run test -- -v` printed them for every test, in a debug build and in a release build; logs are p-debug.log and p-release.log under /scratch/agent1/darg/U-Y7BYPACDBDZWEMHL. The table is the maximum over the tests that run the site. The two builds' columns are equal for every site; where a column is shared in the table it is both. A peak read this way can still be short, so it is not trusted until the mutation below runs: `room_over(P) = P` passes in both builds and `P - 1` fails.

### The arenas (bytes; old size, peak (debug = release), new size = room_over(peak))
| site (constant) | old | peak | new |
|---|---|---|---|
| axes_fixture steers_towards_minus_x (STEER) | 8 MB | 34 408 | 45 056 |
| axes_fixture rolls_towards_plus_z (THROTTLE) | 8 MB | 34 408 | 45 056 |
| axes_fixture steered_motor (STEERED_MOTOR) | 8 MB | 2 688 | 4 096 |
| axes_fixture unsteered_motor (UNSTEERED_MOTOR) | 8 MB | 2 688 | 4 096 |
| brake_fixture locks_and_slides (LOCKS) | 64 MB | 159 208 | 200 704 |
| brake_fixture brakes_by_the_pedal (PEDAL) | 64 MB | 713 320 | 892 928 |
| brake_fixture brakes_at_eight_tenths (EIGHT_TENTHS) | 128 MB | 320 128 | 401 408 |
| brake_fixture brakes_at_full_pedal (FULL_PEDAL) | 128 MB | 319 344 | 401 408 |
| brake_fixture brakes_by_the_handbrake (HANDBRAKE) | 64 MB | 430 840 | 540 672 |
| brake_fixture brakes_on_a_patch (PATCH) | 64 MB | 193 624 | 245 760 |
| bump_fixture takes_a_ridge_at_a_walk (WALK) | 32 MB | 408 808 | 512 000 |
| bump_fixture meets_its_stop_at_speed (STOP) | 64 MB | 252 808 | 319 488 |
| bump_fixture holds_the_ridge_at_speed (HOLD) | 64 MB | 1 001 608 | 1 253 376 |
| bump_fixture pins_its_miss_of_the_stop (PIN) | 64 MB | 252 808 | 319 488 |
| bump_fixture crosses_two_diagonal_steps (DIAGONAL) | 32 MB | 1 267 700 | 1 585 152 |
| coast_fixture slows_by_the_rolling_resistance | 16 MB | 193 624 | 245 760 |
| drive_fixture accelerates (ACCELERATES) | 32 MB | 284 008 | 356 352 |
| drive_fixture straight_drive_report (STRAIGHT) | 64 MB | 1 126 408 | 1 409 024 |
| drive_fixture spin_follows_the_road (SPIN) | 64 MB | 1 410 424 | 1 765 376 |
| drive_fixture clamps_without_fast_rotation (CLAMP) | 32 MB | 284 008 | 356 352 |
| drive_fixture is_limited_by_grip (GRIP) | 256 MB | 65 608 | 86 016 |
| grip_change_fixture crosses_a_patch (PATCH) | 64 MB | 341 816 | 430 080 |
| grip_change_fixture loses_grip_at_a_set_time (LOSS) | 64 MB | 378 648 | 475 136 |
| landing_fixture lands_from (FROM) | 16 MB | 388 156 | 487 424 |
| landing_fixture lands_at (AT) | 16 MB | 503 906 | 630 784 |
| landing_fixture constraint_hertz_is_recorded (HERTZ) | 16 MB | 388 090 | 487 424 |
| obstacle_fixture stops_at_a_wall (WALL) | 16 MB | 128 008 | 163 840 |
| obstacle_fixture crosses_a_strip (STRIP) | 16 MB | 128 008 | 163 840 |
| obstacle_fixture meets_a_step (STEP) | 32 MB | 440 008 | 552 960 |
| overlap_fixture, both scenarios (ARENA_BYTES; both peak 2 688) | 1 MB | 2 688 | 4 096 |
| rest_fixture sinks_with_sleep_off (SINK) | 16 MB | 159 208 | 200 704 |
| rest_fixture settles_at_rest (SETTLE) | 16 MB | 627 208 | 786 432 |
| rest_fixture load_matches_the_momentum (LOAD) | 16 MB | 50 008 | 65 536 |
| rest_fixture rings_down (RING) | 16 MB | 627 208 | 786 432 |
| rest_fixture sleeps_and_wakes (SLEEP) | 16 MB | 453 528 | 569 344 |
| rest_fixture holds_on_a_slope (HOLD) | 16 MB | 159 208 | 200 704 |
| rest_fixture rolls_down_a_slope (ROLL) | 16 MB | 96 808 | 122 880 |
| shape_fixture coasts (COAST) | 16 MB | 1 419 528 | 1 777 664 |
| shape_fixture resists_by_the_spec (RESIST) | 16 MB | 315 208 | 397 312 |
| shape_fixture steers_standing_still (STEER) | 16 MB | 291 850 | 368 640 |
| stability_fixture cells_at | 64 MB | 4 508 216 | 5 636 096 |
| stability_fixture fine_step_cell | 64 MB | 18 734 216 | 23 420 928 |
| stability_fixture repeats_to_the_bit | 64 MB | 3 404 200 | 4 255 744 |
| step_rate_fixture rides_the_road_unsunk (RIDE) | 64 MB | 752 008 | 942 080 |
| step_rate_fixture launch_travel_moved (LAUNCH) | 64 MB | 2 688 | 4 096 |
| tilt_fixture tips_where_the_mass_says | 16 MB | 96 808 | 122 880 |
| tilt_fixture labels (judge_side) | 1 MB | 1 452 | 4 096 |
| turn_fixture locks_at_standstill (LOCK) | 16 MB | 34 408 | 45 056 |
| turn_fixture follows_the_bicycle (BICYCLE) | 16 MB | 318 424 | 401 408 |
| turn_fixture slides_at_the_limit (SLIDE) | 32 MB | 144 646 | 184 320 |
| workers_fixture agree_between_workers | 16 MB | 41 376 | 53 248 |
| box car vehicle (box_car_fixture::VEHICLE_BYTES), about 45 sites in src/sim/wheel_*_test | 1 MB | 6 472 | 8 192 |
| wheel_drive_test, first test (two vehicles; TWO_VEHICLES_BYTES) | 2 MB | 12 952 | 16 384 |
| box_car_fixture_test, the three spec tests (SPEC) | 1 MB | 6 448 | 8 192 |
| box_car_fixture_test refusals (REFUSAL) | 1 MB | 33 776 | 45 056 |
| box_car_fixture_test no inertia (NO_INERTIA) | 1 MB | 22 224 | 28 672 |
| box_car_fixture_test tub (TUB) | 1 MB | 9 168 | 12 288 |
| the 4x4's load (classic_fixture::W_4X4_BYTES): classic_w_brake, classic_w_stability_shape_tilt and classic_w_rest_drive but its drift control | 160 MB, 256 MB, 128 MB | 107 428 784 | 134 287 360 |
| the 4x4's drift control (W_4X4_DRIFT_BYTES), classic_w_rest_drive | 160 MB | 107 434 088 | 134 295 552 |
| the 4x4's theory tests (W_4X4_THEORY_BYTES), classic_theory | 256 MB | 107 436 584 | 134 299 648 |

The 4x4 caps were 128 MiB (134 217 728) in the stability, shape and tilt tests and larger in the others. The new W_4X4_BYTES is 69 632 over 128 MiB, the drift control's 77 824 and theory's 81 920: this unit does not shrink those, it derives the cap from the peak, and the peak plus a quarter is a little more than 128 MiB. Those three constants are the sites of the 4x4 where a test reaches its own peak: the rest of what a rig load needs is the same 107 MB in each.

### Not resized
src/assets/classic_rig_test, step_rate_test, classic_cornering_test, classic_world_test, session_test, pack_test, pilot_test, game_test and their like (rows of other units; most hold the world or the stage, with peaks this unit did not read), and src/sim/paving.pmr, which another task is changing.

### The mutation
One mutation shows every cap at once: `room_over` returns exactly `peak - 1` (no margin, no page rounding), put in `arena_fixture.pmr` and taken out. The suite was run in the debug build (A) and in the release build (G); the two failed the same 117 tests, 0 build errors.
- Every test arena (the box car's VEHICLE_BYTES, TWO_VEHICLES_BYTES and box_car_fixture_test's, the 4x4's three constants) failed on `allocation of N bytes failed: test is full` at its own load: `box_car_fixture.pmr:83 in chassis_of` for the 48 box car tests, `rig.pmr:200 in Rig.derive` or `reader.pmr:312 in Reader.of` for the 4x4's, `box_car_fixture_test.pmr:75 in refusal` for the refusals and no-inertia test. Every test in src/sim/wheel_*_test, box_car_fixture_test, classic_w_*_test and classic_theory_test that makes an arena is among the failures. The first test of wheel_drive_test failed at its second vehicle, `box_car_fixture.pmr:83 in chassis_of` from `wheel_drive_test.pmr:12`, after the arena of `accelerates` was let through (run D), which is how the 12 952 was found.
- A test arena that fails first hides the fixture arena it would run next, and a fixture arena that fails first hides the one after it, so the rest were reached by letting the earlier ones through (a `+ 2^28` on the cap, in a run of its own, taken out): B with the box car's and the 4x4's test arenas let through, C with `rides_the_road_unsunk`, `holds_the_ridge_at_speed` and `straight_drive_report` also, D with `accelerates` and the tilt arena also. In B, C and D every fixture site failed on its own arena, `allocation of N bytes failed: test is full` (or `labels is full` for the tilt's label arena): the sites that appeared in B are axes (4), brake (6), bump takes_a_ridge, meets_its_stop, pins_its_miss and crosses_two_diagonal_steps, coast, drive accelerates, straight_drive_report, spin_follows_the_road, clamps_without_fast_rotation, is_limited_by_grip, grip_change (2), landing lands_from and constraint_hertz, obstacle (3), overlap (2), rest (7), shape (3), stability (3), step_rate (2), tilt, turn (3) and workers; C added bump holds_the_ridge_at_speed and landing lands_at, which `holds_every_gate` runs only after the arenas before them; D added the tilt labels arena (`tilt_fixture.pmr:143: allocation of 64 bytes failed: labels is full`).
- The converse: with `room_over` returning exactly `peak`, the whole suite passed in the debug build and in the release build, the two arena tests of `room_over` and wheel_drive_test's first test apart (that test's cap was 2 x VEHICLE_BYTES, 12 944 at an exact fit, 8 bytes short of its 12 952, which is why it has its own constant now). So each peak is exact: it fits at P and not at P - 1, in both builds.
- The two tests of `arena_fixture_test` fail under every one of these runs because they test the rule itself.
Each mutation was taken out and the suite passed again (Runs).

### Runs
- `mise run test-timing` alone first: 1 passed.
- `mise run check`: passed. `mise run fmt`: no change left.
- `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test`: 1059 passed, 0 failed; `mise run test -- --release`: 1059 passed, 0 failed.
- `mise run box3d-test`: 118 passed.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: a fixture's peak read at `finish` can be short, because a fixture may go on allocating after it (shape_fixture's was 3 times short); read it where the arena last grows, and let the mutation prove it: the peak is the cap at which the suite passes and one byte less fails.
- [ ] learning: a cap shared by a file's sites hides the sites with smaller peaks (the first version of this unit shared one per file: a launch ran at 1/350 of its cap); `room_over(P) = P - 1` over the whole suite finds every cap that is not its own peak, though a test arena that fails first hides the arena after it, so let the earlier ones through to reach it.
- [ ] decision: Fixture arenas are capped at room_over of their measured peak, so a cap catches growth. Why: P7 governs the W tasks, which must not grow an arena pre-emptively; this unit deliberately sets caps from measurement, which P7 does not forbid, and it raised the 4x4's cap by up to 81 920 bytes over 128 MiB because the cap is derived from the peak. Whether P7's text should now say so.
- [ ] backlog: the arenas this unit left (classic_rig_test, step_rate_test, classic_cornering_test, classic_world_test and the 512 MB to 2 GB session, pack, pilot, game tests) are far over their peaks too, as the 4x4's 107 MB load is in all of them.
- [ ] process: `pomar test` prints nothing of an arena's peak; reading it took a measurement edit across about 20 files. An exit report or a `--memreport` for tests that names the peak of an arena at its end would make the P7 reading one command.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 sized the box car's and the 4x4's W arenas from their peaks and a quarter; mutation and runs in Evidence
- 2026-12-17 review: each site has its own peak, the `peak - 1` mutation over the whole suite, release peaks, P7 as a decision, the threshold in arena_fixture
