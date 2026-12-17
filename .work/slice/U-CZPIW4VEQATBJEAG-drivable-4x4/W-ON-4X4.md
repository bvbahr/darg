# w-on-4x4: plan (slice U-CZPIW4VEQATBJEAG drivable-4x4, pomar line)

Surveyed at pomar 4c05bf88 and checked again at 8b830ede and 77a7a8ce. Revised after astra's round 1 (/opt/coding/share/darg/agent-herder/darg-pomar.w-on-4x4-plan-review.01MA1G746AKR2A86NZDM1531A7.8.md), round 2 (…01MA1HAF09RV2JFDR2J09DA8J6.8.md) round 3 (…01MA1JA5TATVARSVTVFGCKVAJY.8.md) and round 4 (…01MA1KD51Q94SYG2NH3WXAG37E.6.md), the lead's four decisions on round 2 and the lead's two on round 4 (P6's local figures beside CI's verdict; T6 keeps the four car-independent tests). Nothing was built or run. Every 4x4 figure below is quoted from a record, or worked from the golden file and the code and marked as worked.

Q10 was answered (a), so DESIGN.md's "replaced" and "added" columns are gates.

Sources:
- .work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/DESIGN.md:93-127: the §4 table, the W7 patch rule at :125 and the deletion at :127. PLAN.md:69-72: the w-on-4x4 criteria.
- D-RROSXRHNS2OXYSRJ: the owner's step-rate bounds.
- The Goose line's main, in the checkout /home/agent1/devel/darg, read with `git -C /home/agent1/devel/darg show main:<path>`: .work/decisions/D-2DG5BJ2GEKOAFV5T-the-w-gates-hold-at-the-game-s-step-the-60-hz-figu.md (the rate of each gate), .work/milestone/U-CYOKJ7DQOPD7RTFN-physics-and-vehicles/STATE.md (that line's figures and mutations, :49), src/tests/{grip,bump,obstacle}_tests.goose.

## 1. Survey: where each row runs today

The 4x4 only comes through the rig: `classic_fixture::fetched` -> `RigInputs.read` -> `derive`. Tests that read the pack therefore live in src/assets, because tools/check-imports.py PROTECTED keeps sim and content from reading files. Offline they skip and pass; CI sets DARG_REQUIRE_VEHICLE_SOURCES, which makes a skip a failure. Two private copies of the same helper exist today: src/assets/step_rate_test.pmr:34 and src/assets/game_fixture.pmr:37, both `the_4x4`.

| row (DESIGN line) | status | where it runs now |
|---|---|---|
| W0 axes (:95) | box car only | src/sim/wheel_axes_test.pmr -> axes_fixture (4 checks) |
| W1.1 rest (:96) | partial | The new bounds run on the 4x4 at both rates: src/assets/classic_world_test.pmr:113-126, :151. W's own, `rest_fixture::settles_at_rest`, on the box car at 60/4 only (Config.standard hard-coded at rest_fixture:78). |
| W1.2, W1.3 (:97) | box car only | rest_fixture::rings_down, sleeps_and_wakes, 60/4 hard-coded (:237, :296, :339, :375) |
| W1.4 slope (:98) | box car only | rest_fixture::holds_on_a_slope, rolls_down_a_slope |
| W2 launch, spin (:99) | box car only | drive_fixture::accelerates, spin_follows_the_road, clamps_without_fast_rotation |
| W2 drift (:100) | partial | Shipped gate on the 4x4: step_rate_test.pmr:68. 60/4 recorded at :84. Missing: the centred control; `accelerates` still judges W's 60/4 drift (drive_fixture:71). |
| W2.5 road drop (:101) | done | step_rate_fixture.pmr:34-56, 117-119. Its comparison is unowned until T2a. |
| W2 traction (:102) | box car only | drive_fixture::is_limited_by_grip, 60/4 hard-coded |
| W3.1-W3.4 (:103-106) | box car only | brake_fixture. The pedal's fine run is 240/4 (brake_fixture:289), not shipped. W3.2's added gates do not exist. |
| W5 (:107) | box car only | turn_fixture. W5.3 pinned with known_to_miss (turn_fixture:152), B-QLEIBHNCT5GDXGXW, 0.614. |
| W6.0 (:108) | done, car-independent | car-free src/sim/wheel_overlap_test.pmr -> overlap_fixture, kept. The 4x4's own is src/assets/classic_overlap_test.pmr. No comparison applies. |
| W6 run 1 (:109) | box car only | bump_fixture::takes_a_ridge_at_a_walk, Config.standard hard-coded (:210) |
| W6 0.20 m at 6 m/s (:110) | missing | |
| W6 run 2 (:111) | done | step_rate_test.pmr:341 -> pins_its_miss_of_the_stop_at_speed (bump_fixture:393-402). Shipped: holds_the_ridge_at_speed in holds_every_gate. Its comparison is unowned until T3. |
| W6.1 (:112) | box car only | inside takes_a_ridge_at_a_walk (SPEED_KEPT 1.01; clearance by `Underside.of`, bump_fixture:115-145). The matched flat coast is missing. |
| W6.3 (:113) | box car only | crosses_two_diagonal_steps; static load by `Corner.derive` (bump_fixture:445), centred shares |
| W7.1 (:114) | box car only | grip_change_fixture::crosses_a_patch, known_to_miss, B-2JWDYYZF2FYR6WIU, 0.782 |
| W7.2 (:115) | box car only | grip_change_fixture::loses_grip_at_a_set_time; the unswitched control is missing |
| W8 (:116) | partial | Shipped `lands_at` in holds_every_gate (landing_fixture:172-184). W's 60 Hz matrix and constraint_hertz_is_recorded on the box car only. |
| W9 (:117) | box car only | stability_fixture, workers_fixture. 15/1 is an expected failure (stability_fixture:129-152). |
| W10.1 (:118) | box car only | shape_fixture::coasts, steers_standing_still |
| W10.2 (:119) | partial | shape_fixture::resists_by_the_spec (:152-160) and coast_fixture::slows_by_the_rolling_resistance inject their own 0.015. |
| W11.1-W11.3 (:120-122) | box car only | obstacle_fixture. W11.3 expects "neither climbed nor stopped" (:264-268, B-ZSNZBLLVKFOF54B7). |
| W12 (:123) | box car only | tilt_fixture::tips_where_the_mass_says, positive banks only, unsigned lean (`lean_from`, tilt_fixture:54-65) |

### Who calls what

- `box_car_fixture`: the 14 src/sim/wheel_*_test.pmr files (axes, rest, drive, brake, turn, bump, grip_change, landing, stability, workers, shape, coast, obstacle, tilt; wheel_overlap_test is car-free), src/sim/box_car_fixture_test.pmr and src/sim/goose_car_fixture.pmr.
- `goose_car_fixture` (the Goose line's historical 1785 kg box car, not the Goose 4x4): only src/sim/goose_parity_test.pmr. That test calls, in Record mode, the signatures that T2a, T2b, T3, T4, T5a and T5b change (rest, drive, brake, landing, stability, workers, shape, obstacle, tilt, turn, bump and grip_change fixtures). T1 retires both files (lead's decision 1), so no parallel task meets them.
- goose_parity_test also holds the only test of `car::full_lock_tangent`'s InnerWheel branch (car.pmr:115-125): its first test asserts 35 degrees on the inner wheel with LockAt.InnerWheel. The rig and the box car use Centreline. T1 rehomes that check.
- src/sim/box_car_fixture_test.pmr calls box_car_fixture (spec, TEXT, chassis_of, Tub), Corner.derive, car::steering_angles, Vehicle.centred, scenario_fixture::create_world with Config.standard(), car::Car.build and CarSpec.parse. No parallel task changes any of these: T1 keeps Corner.derive, create_world and Config.standard. It stays untouched until T6.

After T6 the following have no caller: `car::Vehicle.centred`, `suspension::Mount.centred`, `suspension::Corner.derive`, `suspension::axle_share`, `car_spec::CarSpec.parse` and its readers. `car_spec::geometry_fault` is the rig's, and stays.

Other matches for DESIGN:127's search: src/assets/session_test.pmr:213 (the literal "box_car"); prose at src/sim/car.pmr:43, src/content/car_spec.pmr:3, src/content/vehicle_tuning_test.pmr:7, src/sim/overlap_fixture.pmr:3, src/sim/rest_fixture.pmr:136, src/sim/workers_fixture.pmr:5. Outside src, stale but not bound by the search: physics/wheel_contact_test.pmr:40, 955.

## 2. Harness defects the 4x4 exposes (T1 fixes them)

H1, centred mounts. `suspension::Corner.derive(spec, place, g)` builds a corner from `Mount.centred`, half of `axle_share` each side. The 4x4 carries skelly's per-corner shares in `vehicle.mounts`. The right call is `car::corner(&vehicle, place, g)`. Sag and the stops do not depend on the share; sprung_kg, joint hertz and joint damping do. Reduced mass depends on the anchor's lever arms (suspension.pmr:77-100), not on the share. Call sites: axes_fixture:83, stability_fixture:101, scenario_fixture:249, bump_fixture:290, :445 (W6.3's static load), :634, landing_fixture:81, rest_fixture:91, theory_fixture:61-62, :96, :138.

H2, theory from the spec alone. theory_fixture reads only the spec.
- `squat` doubles each left corner; `front_roll_stiffness_share` and `roll_in_a_corner` take half_track for every lever.
- `centre_height` takes chassis.centre.y as a height above the ground; the 4x4's frame stands `car::placement_offset` (7 mm) above it.
- `tipping_bank` is symmetric about the centreline; the 4x4's whole centre is at x = -0.0230 m.
- `rear_brake_margin` splits the rear axle's transfer evenly and works at full pedal only.

H3, placement in workers. workers_fixture:128 builds each car at y = 0, 7 mm low for the 4x4, and `drive_crowd` returns only final transforms, so nothing can see the placement before stepping.

H4, the private share rule. rig.pmr:329-345 `load_shares` is private to the rig and typed on `car::WHEELS`. car imports suspension (car.pmr:15-18), so moving it into suspension unchanged makes a cycle. T1 moves it into suspension typed on a corner count suspension owns (`pub let CORNERS = 4`, equal to PLACES.len()), with the mathematics unchanged; `car::WHEELS` stays as it is, and the rig calls `suspension::load_shares`.

H5, arenas. Fixture arenas range from 8 MB to 256 MB. Source inspection does not establish whether they hold the 742-box chassis. Each task measures them (preamble P7).

Unchanged: `Underside.of` already reads every chassis box. Static sag is already in the rest pose.

### The golden figures the plan works from

tools/skelly-golden/classic_4x4_golden.json: whole mass 1687.0 kg at (-0.0229977, 0.6407941, 0.0826706); chassis 1580.6 kg at (-0.0245458, 0.6591576, 0.0835235), inertia (2878.9, 2971.5, 581.96); each wheel 26.6 kg. chassisLoadShare by fitting (left is +x, rig.pmr:240): front_wheel_far FL 0.2444031, front_wheel_near FR 0.2609211, rear_wheel_far RL 0.2390788711, rear_wheel_near RR 0.2555969 (classic_4x4_golden.json:38-91). The golden file lists -x first, so it is matched by fitting id, as classic_rig_test.pmr:12-16 does.

The spec (classic_rig_test.pmr:224): R 0.375; tyre_friction 0.775 (0.75 and 0.8); half_track 0.743; front z 1.34, rear z -1.2 (L 2.54); pedal 900 front, 850 rear; handbrake 0 / 1700; body_hertz 2.0. mass.pmr disc_inertia: I = m R^2 / 2 = 1.870313 kg m^2.

## 3. Settled

- Q-L1, W7's settling is 0.3 s (grip_tests.goose:34, :176). The unswitched control is read from switch + 0.3 s to switch + 1.5 s. W's switched window, 0.2-1.0 s after the switch (grip_change_fixture:267-268), is kept.
- Q-L2, box_car_fixture_test is rehomed in T6:
  - kept, as tests on a `CarSpec` built in code: the suspension figures per axle (399.5 / 390.8 kg, sag 0.0621 m, reduced mass 25.17 / 25.16 kg, joint hertz 7.97 / 7.88, damping 2.79 / 2.76), the Ackermann angles (33.0 / 25.2 degrees), geometry_fault's centre-between-the-axles refusal, and Car.build's refusal of a tub of no extent;
  - parser-only, going with the parser: cites, unknown key, lock_at's words, and the zero-inertia refusal. Zero inertia is refused in `Chassis.read` through MIN_INERTIA (car_spec.pmr:128-144); `geometry_fault` checks only axle order and the longitudinal centre (:118-126), and the rig has no inertia check, so no production seam survives for it.
- Q-L3, W6 run 2 at 60/4 is covered by bump_fixture:393-402. T3 adds no test to run 2 and owns its comparison.
- Q-L4, W2's 8 % is judged along the car's instantaneous forward (`scenario_fixture::speed`, :466-468).

## 4. Expected failures: old and new kept apart

`scenario_fixture::known_to_miss` (:723-728) passes any finite miss; it is not a capped exception. The box car's expectations stay with the box car's callers until T6. The 4x4 is judged against the specification, and nothing is inherited or invented for it.

| row | the box car's (old; stays until T6) | the 4x4's (new) |
|---|---|---|
| W5.3 | known_to_miss, 0.614 (B-QLEIBHNCT5GDXGXW) | W's bound judged, no pin |
| W7.1 | known_to_miss, 0.782 (B-2JWDYYZF2FYR6WIU) | W's bounds judged, no pin |
| W9 at 15/1 | must fail the upper stop (B-MQZM3AZ76IWF3Y2H) | every cell judged |
| W11.3 | must neither climb nor stop (B-ZSNZBLLVKFOF54B7) | the Q10(a) predicate |
| W6 run 2 at 60/4 | - | the owner's pin in (30, 35] mm, in place (step_rate_test:341) |

Each fixture that holds an old expectation takes it as an argument: the box car's caller passes the old one, the 4x4's caller the specification's. Verified misses and escalation: preamble P9.

## 5. Tasks, order and the comparison

```
T1  w-harness-4x4                  alone, first
then at most 3 at once (AGENTS.local.md parallel: 3), any order; the files are disjoint (P8):
  T2a w-rest-drive-4x4             W0, W1, W2 (+ W2.5's comparison)
  T2b w-brake-4x4                  W3
  T4  w-turn-grip-4x4              W5, W7 (the patch rule; the milestone PLAN line)
  T3  w-bump-landing-4x4           W6, W6.1, W6.3, W8 (+ W6 run 2's comparison)
  T5a w-obstacle-4x4               W11
  T5b w-stability-shape-tilt-4x4   W9, W10, W12
T6  box-car-removal                after all six have merged
```

Start with T2a, T2b and T4: T4 may end on an owner-gated outcome. T3, T5a and T5b follow as slots free.

The comparison lives where T6 can read it after the row tasks finalize: T1 adds to the slice's STATE.md, under `## Evidence`, a `### W-on-4x4 comparison` with one `#### Tn` heading per row task, each over an empty table (row | rate | 4x4 | box car | Goose 4x4). Each row task fills only the table under its own heading, so parallel PRs touch lines that are separated by unchanged headings and merge cleanly. W6.0 is listed under T1's heading as "car-independent: no comparison". T6 audits these tables.

Backlog edits, each with one owner: B-QLEIBHNCT5GDXGXW and B-2JWDYYZF2FYR6WIU T4; B-ZSNZBLLVKFOF54B7 T5a; B-MQZM3AZ76IWF3Y2H T5b. B-OL2FC6ITFH6L7KHE and B-XB6XZPM3RJ3DGBER: no task edits them; T6 checks they still read true.

## 6. Owner questions, asked only after a verified miss (P9)

No sheet is written before a task has reported a verified miss. The lead then puts the question through dert with the miss's figures.

- Q-O1, W6.1: the 4x4's speed at the first sample at which both rear tyres clear the 0.10 m ridge, over its matched flat coast's speed at the same displacement, is below 0.6 at 60/4. Is [0.6, 1.0] changed, or is the miss held as a tracked exception with a cap derived from the bound?
- Q-O2, a W gate the 4x4 misses (W5.3, W7.1, a W9 cell, W3.2's added gates): a tracked exception with a cap derived from the bound, or a change of the specification?
- Q-O3, W11.1's control: with continuous collision off the 4x4's chassis does not pass the far face by more than 0.1 m. Is the scenario changed, or the control dropped?

The W7 rule's third outcome is the lead's diagnosis, not an owner question (DESIGN:125).

## 7. Not determined

- No 4x4 figure for any new row; nothing was run.
- Whether the lighter rear locks at full pedal. Theory cannot say (T2b's brief, "What theory can and cannot say"); the run decides it.
- The 4x4's rest clearance under the tub (T3 computes it before running).
- Whether the arenas hold the 742-box chassis.
- Which rows main's records state a Goose 4x4 figure for. Each row task reports it.

---

The lead hands out each brief with the common preamble pasted above it. Each brief is complete with the preamble and nothing else.

## Common preamble

**P1. What to read first.** AGENTS.md, AGENTS.local.md, PILLARS.md, and pomar's own AGENTS.md (`$(mise where github:bbodi/pomarlang)/AGENTS.md`) before writing pomar. Do the work in your own worktree, on a branch for your unit; commit as you go, coherently.

**P2. Setup, once per worktree.**
- `mise trust && tools/project-mise mise install --locked` fetches the pinned compilers.
- `git submodule update --init physics/box3d` checks out the Box3D sources; never commit files inside it.
- `mise run install-hooks` (it needs `extensions.worktreeConfig`, which the clone owner sets; if it asks, report to the lead, do not set it).
- `export DARG_BUILD=/scratch/agent1/darg/<your unit id>`. Build output and caches go there, never into the checkout, /tmp or ~. Other temporary files go under /scratch/agent1/darg/<unit id> too.
- `mise run fetch-vehicle` fetches the 4x4's sources. Without them the 4x4 tests skip and pass, which proves nothing: run every 4x4 test with `DARG_REQUIRE_VEHICLE_SOURCES=1` set, so a skip fails, as CI does.

**P3. Commands.** Only through `mise run`; any other pomar command as `mise x -- pomar …`.
- `mise run check` before every commit; `mise run test-timing`, alone, before every commit.
- `mise run test` for the tests (`mise run test -- --run NAME` for one; `mise run test -- --release` for release).
- `mise run box3d-test` before the PR.
- `mise run fmt` before you finish.
- After a change to a check or a hook: `mise run test-check-imports` and `mise run test-hooks`.
- No test is named `test_timing_`: none here judges wall-clock time or threads. An expensive deterministic test is split into more test functions, never tagged. Record each new test's wall time in Evidence as information.

**P4. The car, the rates, the variants.**
- Tests that build the 4x4 live in src/assets (tools/check-imports.py PROTECTED keeps sim and content from reading files).
- The W variant: `classic_fixture::w_4x4(allocator)`, the rig's 4x4 at rolling resistance 0 (DESIGN §4: "Rolling resistance is 0 in every run unless the row says production"). Production: `classic_fixture::the_4x4(allocator)`, only where a row says production (W10.2, W11.3).
- 60/4 is `scenario_fixture::Config.standard()`. Shipped is `step_rate_fixture::config_at(step_rate::CHOSEN)`, 240 Hz in 8 sub-steps. `Config.stepped_at(240)` is 240/4 and is not shipped.
- The box car's run of a row is its existing src/sim/wheel_*_test.pmr caller, which keeps its figures unchanged until T6.

**P5. The baseline.** Before changing anything, on your branch's first commit, run `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- -v > /scratch/agent1/darg/<unit id>/baseline.txt 2>&1`. `-v` is what makes pomar print a passing test's output (pomar's README, "pomar test file.pmr --run name -v"; without it only a failing test's output is shown, and the figures are lost). Check the capture before relying on it. `mise x -- pomar test src --list` prints ids, `module.test_name`, and `--run` filters on them; the `run`, `ok` and `FAIL` lines print the display name, which is `test_name` alone unless another test has the same name, and only then the id (pomar 0.1.1 main.c:2520-2531, name_tests). So for every id the list gives for your rows' wheel_*_test files, take its display name (the part after the module, or the whole id where that test_name occurs twice in the list) and find a `run` line and an `ok` or `FAIL` line with it, and under it, indented, the lines of the fixture functions it calls: `label = value` (record, within, near) or `label <verdict>` from `scenario_fixture::check` (in Record mode `label recorded`, scenario_fixture.pmr:744-747), which is a verdict, not a figure, or `label: N wheel readings, at least M recorded` from `scenario_fixture::covers` (scenario_fixture.pmr:764-766), a coverage report. A test that calls no fixture's reporting, such as wheel_stability_test's pitch-and-roll test (plain asserts), prints nothing under it; its evidence is the runner's `ok` line. Every box car figure of your rows must read the same at the end (the same command, captured again): a fixture change that moves one is wrong. The baseline's lines are also the box car's column of the comparison.

**P6. The comparison.** For every row you own, fill the table under your own `#### Tn` heading in the slice's STATE.md (`### W-on-4x4 comparison` under `## Evidence`), one line per row and rate:
- the 4x4's figure, from your test's output captured locally with `-v` (P5's command), and beside it CI's verdict on that test (pass or fail, with the run's link). These are two different things: CI runs `mise run test` and `mise run test -- --release` without `-v` (.github/workflows/pomar.yml:107-117), so its log holds no passing figure, and its verdict is not evidence that CI produced the same figure. The workflow is not changed by this slice;
- the box car's figure, from P5's baseline;
- the Goose 4x4's figure where main's records state it, or "main states none". Read main with `git -C /home/agent1/devel/darg show main:<path>`: .work/decisions/D-2DG5BJ2GEKOAFV5T-the-w-gates-hold-at-the-game-s-step-the-60-hz-figu.md, .work/milestone/U-CYOKJ7DQOPD7RTFN-physics-and-vehicles/STATE.md, and the Goose S4 (U-G5LR22KCG5ZHPFIS) Evidence as it stood at af26120^. Cite the path and line of each figure.
Touch no other heading's table.
Where a cell has no measurement, it says why, in one of these words, and never holds an invented or a nearby figure:
- box car: "none: no box car run" where the row or its gate is new on the 4x4 (the W6 0.20 m ridge at 6 m/s, W6.1's matched-coast ratio, W3.2's added gates, W7.2's unswitched control, W11.3's outcome predicate, W2's centred control); "none: not run at <rate>" where the box car runs the row but not at that rate (for example shipped, where its caller runs 60/4 only); "none: recorded, not printed" where the fixture computes it but the baseline holds no line for it.
- Goose 4x4: "main states none" where the records P6 names hold no figure for the row and rate.
- 4x4: never empty. A figure the run prints, or the verified miss of P9 with its figure.

**P7. Arenas.** For every arena your 4x4 runs use, read `mem::usage(&arena).peak` (std/mem.pmr) under `mise run test` and under `mise run test -- --release`. Resize only an arena that fails, to a size given from the measured peak and a written margin, and write the peak, the margin and the size in Evidence. Nothing is resized in advance. Where an allocation failure stops the run before a peak can be read, enlarge that arena temporarily (up to four times its size, or 1 GB, whichever is smaller) only to let the run finish and read its peak; the temporary size is never committed, and the committed size is derived from the peak so read.

**P8. Who owns which shared file.** Edit only files your brief's "Files" lists. If you find you need a change in a file another task owns, stop and report to the lead; never edit it in parallel.

| file | owner |
|---|---|
| src/sim/{theory,scenario,lateral}_fixture.pmr, suspension.pmr, rig.pmr, car.pmr, car_test.pmr; src/assets/{classic_fixture,game_fixture,step_rate_test,classic_cornering_test,classic_rig_test}.pmr; new src/assets/classic_theory_test.pmr; src/sim/wheel_tilt_test.pmr; the slice STATE.md's comparison skeleton | T1 (lateral_fixture: nobody edits it) |
| src/sim/goose_parity_test.pmr, goose_car_fixture.pmr | T1 deletes them |
| src/sim/{rest,drive}_fixture.pmr, axes_fixture.pmr (arena only after T1); wheel_{rest,drive,axes}_test.pmr; new src/assets/classic_w_rest_drive_test.pmr | T2a |
| src/sim/brake_fixture.pmr, wheel_brake_test.pmr; new src/assets/classic_w_brake_test.pmr | T2b |
| src/sim/{bump,landing}_fixture.pmr, wheel_{bump,landing}_test.pmr; new src/assets/classic_w_bump_landing_test.pmr | T3 |
| src/sim/{turn,grip_change}_fixture.pmr, wheel_{turn,grip_change}_test.pmr; new src/assets/classic_w_turn_grip_test.pmr; .work/milestone/U-OTZ33ADLNWQZB23E-physics-and-vehicles/PLAN.md:122 | T4 |
| src/sim/obstacle_fixture.pmr, wheel_obstacle_test.pmr; new src/assets/classic_w_obstacle_test.pmr | T5a |
| src/sim/{stability,workers,shape,coast}_fixture.pmr, tilt_fixture.pmr (arena only after T1); wheel_{stability,workers,shape,coast}_test.pmr; new src/assets/classic_w_stability_shape_tilt_test.pmr | T5b |
| src/sim/box_car_fixture.pmr, box_car_fixture_test.pmr, the 14 wheel_*_test.pmr (deletion), car_spec.pmr; new src/sim/joint_axes_test.pmr and src/sim/scenario_fixture_test.pmr (the four car-independent tests rehomed) | T6 |
| each row's `#### Tn` table in the slice STATE.md | that row task |

Nobody else touches: DESIGN.md, content/, src/assets/classic_world_test.pmr, step_rate_fixture.pmr, any W bound or window not named in your brief.

**P9. A miss, and expected failures.**
- Write no pin, no known_to_miss and no expected failure for the 4x4. Where a fixture holds the box car's old expectation, make it an argument: the box car's caller passes the old one, the 4x4's passes the specification's.
- A 4x4 assertion that fails is a verified miss only when all hold: it fails in Judge mode with the sources fetched, locally and in CI; you have checked the harness (the theory the bound reads, the placement, the window as written, the precondition); its figure, and the shipped-rate figure beside it as a diagnosis, are in Evidence.
- Then stop, record, and report to the lead. Do not change the bound, the window, the run's length or the scenario after seeing the result. The lead takes it to the owner.
- A theoretical figure never proves a cause. A miss is reported as a miss, with the figures, not as "the solver's" or "the car's".

**P10. Every measured claim: derive, disprove, mutate.**
1. Before measuring, write down what would disprove the claim, and derive each new bound or tolerance from the physics, the geometry, the specification or an agreed budget, never from a result. Put the derivation in the test's comment (why and what), and in Evidence.
2. Put a plausible defect in. Run. Confirm that the intended assertion fails, not the build and not a precondition. Take the defect out and confirm the test passes.
3. Record in Evidence, per assertion: the disproof, the defect, and the failure it caused (the assertion's label and the figure).
4. Fill the brief's assertion-to-mutation checklist. Every assertion of every 4x4 test you add has a row. One mutation may cover several assertions only where each of them fails. Where a suggested defect does not fail its assertion, record that and choose another plausible defect.
5. A defect that scales only a reference by f is guaranteed to fail a relative band [e(1-t), e(1+t)] (`scenario_fixture::near`) for any value that passed when f > (1+t)/(1-t), and a band [lo, hi] of a share when f > hi/lo with lo > 0. Prefer such a defect where one is plausible; for an absolute band, or a band whose low end is 0, a shift of the readout larger than the band's width.
6. A checklist row's expected failure must be guaranteed for every value that passed, by the arithmetic of rule 5 or by a stated physical bound (for example: a car whose up lies within b degrees of the vertical has its forward at least 90 - b degrees from it). A defect whose failure depends on what the run happens to do is allowed only with its condition written down, the figure that decides the condition recorded first, and a guaranteed fallback named for when the condition does not hold.
7. Where a defect is "in the run's vehicle" or "in the run only", it is applied after every precondition has been computed and asserted on the unmodified vehicle, so the precondition cannot be what fails.
8. A mutation is temporary and never committed, so it may be put in any file, the files P8 gives another task included (for example T2b's precondition defects in T1's theory_fixture.pmr): apply it, run, record, revert it, and confirm with `git status` that the file is back as it was before the next commit. P8's ownership governs commits only; a task still commits no edit to a file it does not own.

---

## Brief: w-harness-4x4 (T1)

**Purpose.** Make W's fixtures and theory right for a car with per-corner mounts, a placement offset and an off-centre mass; give every row task one way to get the 4x4; retire the Goose parity test so the parallel tasks never meet it. No W row is judged on the 4x4 here.

**What the slice asks.** PLAN.md:69-72: "DESIGN §4's table … each at its rate"; "box_car_fixture.pmr and goose_car_fixture.pmr deleted; each figure recorded against the box car's and the Goose line's where stated." DESIGN §4's W12 row: "W12 tilt | W's (60/4)". W12's bound is [0.8 θ - 0.5°, 1.0 θ + 0.5°] about the theory's tipping angle θ (tilt_fixture SLACK_DEGREES 0.5).

**Changes.**
1. Goose parity, first, before any other change:
   - On the unchanged branch, with P2's setup done, run `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- --run goose_parity -v > /scratch/agent1/darg/w-harness-4x4/goose_parity.txt 2>&1`. `--run` keeps the tests whose id contains the text (pomar's ids are `module.test_name`, so all 22 of goose_parity_test match); `-v` prints a passing test's output, which Record mode's figures are.
   - Before deleting anything, confirm the capture is whole: `mise x -- pomar test src --list | rg '^goose_parity\.'` gives 22 ids. The capture's `run` and `ok` (or `FAIL`) lines show display names, not ids: `test_name` alone, or the whole id where another test anywhere in src has the same test_name (P5). For each of the 22, find its `run` and `ok` (or `FAIL`) line under that name; the summary counts 22; and under each `_recorded` test its fixtures' labels appear, at least one line each that begins with the label: `label = value` from record, within and near, or `label recorded` from `scenario_fixture::check` in Record mode, which prints a verdict word and no value (scenario_fixture.pmr:744-747; for example W9's "the same drive twice …" line). A `label recorded` line counts as that label's verdict, not as a figure, and a `label: N wheel readings, at least M recorded` line from `scenario_fixture::covers` (scenario_fixture.pmr:764-766) counts as its coverage report. The one goose_parity test not named `_recorded` prints no figures; its evidence is the runner's verdict line:

     | test (test_goose_…; the id is goose_parity.test_goose_…) | label prefixes that must appear |
     |---|---|
     | w1_rest_is_recorded | "W1 rest", "W1 rest, sleep off", "W1 load", "W1 ring-down", "W1 sleep", "W1 slope" |
     | w2_drive_is_recorded | "W2 largest speed error", "W2 wheel spin", "W2 control", "W2 traction" |
     | w3_braking_is_recorded | "W3.1", "W3.2", "W3.3", "W3.4" |
     | w6_overlap_filter_is_recorded | "W6.0", "W6.0 control" |
     | w8_landing_from_{a_tenth_of_a_metre, half_a_metre, two_metres}_is_recorded | per test, its height's labels from landing_fixture.pmr:157-162: "W8 drop ${height} m, 2 sub-steps", "…, 4 sub-steps" and "…, 8 sub-steps (control)"; the two-metre test also "W8 drop ${HEIGHTS[2]} m, constraint hertz ${hertz}" (:221) for each CONSTRAINT_HERTZ. Match the numbers as numbers (pomar's float formatting decides whether 2 prints as "2" or "2.0"), not as a typed spelling |
     | w9_step_of_{one_fifteenth, …, one_two_hundred_and_fortieth}_is_recorded | "W9 step 1/15", "1/30", "1/60", "1/120", "1/240" |
     | w9_step_of_one_millisecond_and_repeats_are_recorded | "W9 step 1/1000"; "W9 the same drive twice" as a `… recorded` verdict line, with no value |
     | w9_workers_are_recorded | "W9 workers" |
     | w10_wheel_shape_is_recorded | "W10.1 sphere", "W10.1 prism", "W10.2" |
     | w11_obstacles_are_recorded and …without_continuous_collision… | "W11.1", "W11.2", "W11.3", in each |
     | w12_tilt_is_recorded | "W12" |
     | w5_steering_and_cornering_are_recorded | "W5.1", "W5.2", "W5.3" |
     | w6_bumps_are_recorded | "W6.1", "W6.2", "W6.3" |
     | w7_grip_change_is_recorded | "W7", "W7 variant" |

     The exact wording of each prefix is the fixture's string (rg it in src/sim/*_fixture.pmr if a line reads differently); what is checked is that no called fixture's output is missing. If any is, find why and capture again; never delete with an incomplete capture.
   - Copy the capture's figures into Evidence, labelled as the historical baseline of the Goose 1785 kg box car's parity at Box3D's current pin, and keep the capture file's path beside them.
   - Rehome its only independent check into src/sim/car_test.pmr: a `CarSpec` built in code with `lock_at = LockAt.InnerWheel` and a lock of 35 degrees; `car::steering_angles(spec, 1.0)` turns the inner wheel to exactly the lock, within 1e-6 rad (f32 rounding of an angle near 0.6 rad is about 6e-8). The tyre-friction and mass checks are of the Goose spec only and go.
   - Confirm with `rg -n 'goose_car_fixture|goose_parity' src tools mise-tasks` that nothing else uses them, then delete src/sim/goose_parity_test.pmr and src/sim/goose_car_fixture.pmr.
2. theory_fixture. These take `vehicle: *car::Vehicle`: `centre_height`, `tipping_bank`, `squat`, `load_transfer_per_acceleration`, `rear_lock_deceleration`, `rear_brake_margin`, `roll_in_a_corner`, `side_load_transfer`, `front_roll_stiffness_share`, `front_load_braking`; add `rear_grip_torque` and `rear_lock_hold`. Functions of the spec alone keep the spec. Each derivation goes in the function's comment.
   - Centre height: h = (M_c (c_y + car::placement_offset(vehicle)) + 4 m_w R) / M. The offset applies to the chassis term only; the wheels stand at R.
   - Whole lateral centre: c_x = (M_c chassis.centre.x + m_w Σ hub_i.x) / M.
   - `tipping_bank(vehicle, side)`, side +x or -x: atan(|hub_x(side) - c_x| / h), hub_x(side) the mean x of that side's hubs.
   - Corner stiffness k_i = car::corner(vehicle, place, g).sprung_kg ω², ω = 2π body_hertz. An axle's stiffness is the sum of its two corners'. Roll stiffness Σ k_i d_i², d_i each hub's lateral distance from the hubs' midline.
   - Longitudinal transfer per corner: the axle's transfer M h a / L, split between the axle's two corners in proportion to their stiffnesses, k_i / (k_left + k_right): equal pitch displacement across an axle loads each spring by its own stiffness.
   - `rear_brake_margin(vehicle, place, pedal, g)`, a rolling margin: the deceleration a = pedal × 2 (front + rear pedal_brake_nm) / (R M_eff), M_eff = M + 4 I / R²; the corner's load N = (sprung_kg + m_w) g - its stiffness share of M h a / L; margin = μ N R / (pedal × rear pedal_brake_nm - I a / R) - 1. Both the deceleration and the spin term scale with the pedal.
   - `rear_grip_torque(vehicle, place, pedal, g)`, in N·m: μ N R, N the rolling corner's load as in `rear_brake_margin` at that pedal. T2b's 0.8-pedal precondition compares it with pedal × rear pedal_brake_nm directly.
   - `rear_lock_hold(vehicle, place, pedal, g)`, in N·m: pedal × rear pedal_brake_nm - μ N_locked R, with `place` the only corner locked and the other three rolling. The case is solved for the corner asked for, never carried over from another corner's: its own deceleration is linear and solved in closed form, a = (Σ_rolling pedal × brake_nm / R + μ N0) / (M + 3 I / R² + μ f M h / L), the sum over the three rolling corners (both fronts and the other rear), N0 this corner's static load (sprung_kg + m_w) g and f its stiffness share of its axle; then N_locked = N0 - f M h a / L. Positive: a wheel once locked stays locked.
   - Masses in all of these: M = chassis mass_kg + 4 m_w, m_w = vehicle.spec.tyre.mass_kg (the rig's), I = vehicle.spec.tyre.spin_inertia; nothing is read from golden.
3. suspension gets `pub let CORNERS = 4` and `pub fn load_shares(hubs: [CORNERS]vecmath::Vec3, centre, minimum)`, rig.pmr:329-345's mathematics unchanged. The rig calls it. car::WHEELS is not touched.
4. Every `suspension::Corner.derive` in src/sim/*_fixture.pmr becomes `car::corner(&vehicle, …)`. Why: `Corner.derive(spec, place, g)` builds the corner from `Mount.centred`, half of `axle_share` each side, while the 4x4 carries skelly's per-corner shares in `vehicle.mounts`; `car::corner(&vehicle, place, g)` (car.pmr:60) reads them. Sag and the stops do not depend on the share; sprung_kg, joint hertz and joint damping do. The call sites at 77a7a8ce: axes_fixture:83, stability_fixture:101, scenario_fixture:249, bump_fixture:290, :445 (W6.3's static load), :634, landing_fixture:81, rest_fixture:91, theory_fixture:61-62, :96, :138 (`rg -n 'Corner.derive' src/sim -g '*_fixture.pmr'` lists them). Where a site has only the spec in scope, pass the vehicle down; the box car's vehicle is `Vehicle.centred`, whose mounts are the centred ones, so its figures do not move. `Corner.derive` itself stays until T6.
5. Callers move to the vehicle-taking theory: drive_fixture:73; brake_fixture:73, 198, 246, 277-278, 317, 349; turn_fixture:155; tilt_fixture:109; src/assets/classic_cornering_test.pmr:84, 164-172. Keep classic_cornering_test's assertions true and rewrite theory's comment about "-256 N against a centred reference" so it says what the per-corner figure means.
6. tilt_fixture: `bank_at` takes a signed angle. `Bank` gains `roll`, the signed `scenario_fixture::roll_of` of the run's last sample (positive: the left, +x, side raised); keep `lean`. `tips_where_the_mass_says` finds the threshold on each side, judges each against its own `tipping_bank` with W's band, and asserts that the run at each side's smallest bank found to tip (`find_threshold`'s final `tipped`, whose roll `Threshold` now carries) leans toward that side: a positive bank tilts gravity toward +x (settings_of), so its roll is negative, and a negative bank's is positive. wheel_tilt_test runs the box car on both sides.
7. workers_fixture: `car_in` builds at y = car::placement_offset(&vehicle). Outcome gains `placed: [lanes]f32`, each car's chassis y read right after `car_in` and before the first step. T5b asserts it on the 4x4.
8. stability_fixture's bit-for-bit comparison (same_bits, same_vector, same_turn) moves into scenario_fixture as pub; stability_fixture calls it there. T4 builds W7's prefix comparison on it.
9. src/assets/classic_fixture.pmr: `the_4x4(allocator) -> ?car::Vehicle` (moved from game_fixture) and `w_4x4(allocator)` (the same through step_rate_fixture::without_rolling_resistance). game_fixture and step_rate_test call these; their private copies go.
10. The slice STATE.md (.work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/STATE.md): the comparison skeleton. Why: six row tasks fill it in parallel and T6 audits it after they finalize, so each task's table sits under its own heading and parallel PRs touch lines separated by unchanged headings. Under `## Evidence` (after its comment line), add exactly:

    ```
    ### W-on-4x4 comparison

    Filled by each row task under its own heading only (cells per the plan's P6). T6 audits it.

    #### T1

    | row | rate | 4x4 | box car | Goose 4x4 |
    |---|---|---|---|---|
    | W6.0 | - | car-independent: no comparison | - | - |

    #### T2a

    | row | rate | 4x4 | box car | Goose 4x4 |
    |---|---|---|---|---|

    #### T2b
    ```

    and the same empty table under `#### T2b`, `#### T3`, `#### T4`, `#### T5a` and `#### T5b`, in that order, each heading followed by a blank line, the table, and a blank line. Nothing else in STATE.md changes, beyond your own Evidence and Log lines.
11. New src/assets/classic_theory_test.pmr: theory on the 4x4 (classic_fixture's rig vehicle, the same as `w_4x4` but for the rolling resistance, which no theory here reads) against an oracle worked in the test. The oracle's inputs:
    - from golden (`classic_fixture::Golden`): the chassis' massKg and centreOfMass, and each wheel's chassisLoadShare, matched to the rig's corners by fitting id as classic_rig_test.pmr:12-16 does (the golden file lists -x first);
    - shared with the code under test, read from the rig's vehicle: the wheel mass m_w = vehicle.spec.tyre.mass_kg, the spin inertia, the hubs, R, `car::placement_offset`, μ, the pedals, body_hertz, L and g. The wheel mass is shared on purpose: the pack's wheel mass is allowed 0.1 kg per wheel from golden's (src/assets/pack_test.pmr:209), and a golden 26.6 in the oracle would put that allowance into every tolerance below unannounced;
    - so the oracle's whole mass is M_o = M_c^golden + 4 m_w, its height h_o = (M_c^golden (c_y^golden + placement_offset) + 4 m_w R) / M_o, its lateral centre c_x,o = (M_c^golden c_x^golden + m_w Σ hub_i.x) / M_o, and each corner's stiffness (share_i^golden M_c^golden) ω².

**Observable criteria and their tolerances.** The tolerances are propagated from the rig's agreed agreement with golden: each share within 1e-5 absolute (classic_rig_test.pmr:89-91), each chassis centre coordinate within 1 mm and the chassis mass within 0.1 kg (classic_fixture::is_golden, classic_fixture.pmr:127-131). The wheel mass, hubs, R and offset are shared and add nothing. Through the whole-car formulas a chassis coordinate's 1 mm reaches h and c_x scaled by M_c / M = 0.93693, and the chassis mass's 0.1 kg moves h by |c_y + offset - h| × 0.1 / M = 1.09e-6 m and c_x by |c_x,chassis - c_x| × 0.1 / M = 9.2e-8 m: δh ≈ 0.93802 mm and δc_x ≈ 0.93702 mm at the nominal inputs, taken below rounded outward as δh ≤ 0.9381 mm and δc_x ≤ 0.9371 mm. Notation for what follows: "≈" marks a worked estimate rounded to nearest; "≤" marks a bound rounded outward, with the arithmetic's rounding inside it. Each tolerance is set over the outward bound, never over the estimate. Every bound here, δh and δc_x included, is a first-order propagation at the nominal inputs (golden's chassis, the rig's m_w = 26.6 kg): the chassis weighting M_c / M is evaluated at that wheel mass, not maximised over the 0.1 kg per wheel the pack may differ by. That range moves M_c / M by under 2.4e-4 of itself, far inside each tolerance's margin over its bound; no tolerance changes.
- `rg 'Corner.derive' src/sim -g '*_fixture.pmr'` is empty.
- Every box car figure equals P5's baseline, except the lines change 6 adds for the box car's second side.
- classic_rig_test passes unchanged after the move of `load_shares`.
- classic_theory_test:
  - h within 1 mm of h_o (worked, with m_w = 26.6 and the hubs at y = 0.368: 0.6477941 m, which is golden whole.y + 0.007): δh ≤ 0.9381 mm above.
  - c_x within 1 mm of c_x,o (worked: ≈ -0.0229977 m; the hubs' x sum to zero within the rig's LIKE, so c_x,o is M_c c_x^golden / M_o): δc_x ≤ 0.9371 mm above.
  - each axle's stiffness within 1.1e-4 relative of the oracle's: two shares' 2e-5 over a sum of 0.495 is 4.0e-5, the chassis mass's 0.1 kg over 1580.6 is 6.3e-5; ω and m_w are shared.
  - the front roll stiffness share within 2e-5 absolute of the oracle's (worked 0.5053242): with the hubs' lateral distances shared and equal, the share is F / (F + R) of the axles' share sums, the chassis mass and ω² cancel, and moving each sum by at most 2e-5 moves the ratio by at most 2e-5 × (F + R) / (F + R)² ≈ 2e-5.
  - the squat within 1.6e-3 relative: h's 0.9381 mm over 0.6478 m is ≤ 1.449e-3, stiffness ≤ 4.1e-5, chassis mass ≤ 6.4e-5 (m_w shared); together ≤ 1.554e-3.
  - each rear corner's `rear_brake_margin` within 1e-3 absolute at pedal 1.0 and 0.8. Propagated, each term alone, worst corner and pedal (worked by perturbing the closed forms, each ≈): h by 1 mm, ≈ 6.5e-4 (through the transfer M h a / L); the chassis mass by 0.1 kg, ≈ 1.1e-4 (through M in the deceleration and the transfer, through h's mass weighting, and through the static load share × M_c); every share by 1e-5 in the adverse direction, ≈ 6.9e-5 (through the static load and the stiffness split); m_w, I, R, μ and the pedals are shared and add nothing. All together ≈ 8.3e-4, ≤ 8.5e-4 rounded outward. Worked values (≈): RL +0.0071, RR +0.0703 at 1.0; RL +0.357, RR +0.443 at 0.8.
  - each rear corner's `rear_grip_torque` at 0.8 within 1 N·m: the same perturbations move μ N R by ≈ 0.43 N·m through h, ≈ 0.072 through the chassis mass and ≈ 0.045 through the shares, ≈ 0.55 N·m together, ≤ 0.56 rounded outward (worst corner RR). Worked (≈): RL 893.9, RR 950.4 N·m.
  - each rear corner's `rear_lock_hold` at 1.0 within 1 N·m, each corner solved with itself the only one locked. Propagated as above, through the locked case's own deceleration and its load N_locked = N0 - f M h a / L: h by 1 mm, ≈ 0.494 N·m; chassis mass by 0.1 kg, ≈ 0.065 N·m (M in the deceleration's denominator and the transfer, N0 through share × M_c); shares by 1e-5, ≈ 0.041 N·m; together ≈ 0.600, ≤ 0.61 N·m rounded outward. Worked (≈): RL locked alone, a = 5.372 m/s², N 2851.1 N, hold +21.4 N·m; RR locked alone, a = 5.445 m/s², N 3013.8 N, hold -25.9 N·m.
  - each side's `tipping_bank` within 1.4e-3 rad of atan(l_s / h_o), l_s = |hub_x(side) - c_x,o|: the angle moves by at most (h δl + l δh) / (h² + l²) with δl ≤ 0.9371 mm and δh ≤ 0.9381 mm, which is ≤ 1.368e-3 rad on the -x side (l ≈ 0.7200 m) and ≤ 1.318e-3 on the +x side (l ≈ 0.7660 m). (Independent 1 mm errors in both would give ≈ 1.458e-3 on the -x side, over 1.4e-3: the chassis weighting is what keeps it.) Worked (≈): 49.78 degrees toward +x, 48.02 toward -x.
- car_test: the InnerWheel check of change 1.
- `mise run check`, `mise run test` (with P2's DARG_REQUIRE_VEHICLE_SOURCES) and `mise run box3d-test` are green.

**Files.** May touch: P8's T1 rows, which include the new src/assets/classic_theory_test.pmr, src/sim/car_test.pmr and the comparison skeleton in .work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/STATE.md (plus your own Evidence and Log lines there); src/sim/{axes,stability,bump,landing,rest,drive,brake,turn,tilt,workers}_fixture.pmr only for changes 4-8; delete src/sim/goose_parity_test.pmr and goose_car_fixture.pmr. Must not touch: any W bound or window, box_car_fixture.pmr, box_car_fixture_test.pmr, DESIGN.md, content/.

**Disproofs, written before measuring.** Each criterion above is disproved by its figure falling outside its tolerance. Also: the two sides' tipping angles equal; a threshold run leaning away from its bank's side; a box car figure that differs from the baseline.

**Assertion-to-mutation checklist.**

| assertion | defect | expected failure |
|---|---|---|
| h | drop the placement offset from centre_height | off by M_c/M × 7 mm = 6.6 mm against 1 mm, whatever the rig's own deviation (at most 0.94 mm) |
| c_x | take the whole centre's x as the hubs' mean x (the off-centre mass forgotten, H2's own defect) | 0 against c_x,o = -23.0 mm: off by at least 22 mm against 1 mm |
| axle stiffness | restore `2 × left corner` | front 2 × 0.24440 against 0.50532, rear 2 × 0.23908 against 0.49467: each off by 3.3 % against 1.1e-4 |
| roll share | `2 × left corner` in front_roll_stiffness_share | 0.50550 against 0.50532: off by 1.8e-4 against 2e-5. (Levers from c_x instead of the midline move it by only 1.1e-5 and would not fail.) |
| squat | `2 × left corner` in squat | off by 3.4 % against 1.6e-3 |
| brake margin | split the rear transfer evenly | moves by 0.0136 against 1e-3, at both pedals, both corners |
| grip torque | the corner's load without its share of the transfer | RL at 0.8: 1153 against 893.9 N·m, off by about 259 N·m against 1 |
| lock hold, RL | the locked corner's load without its transfer | RL -303.2 against +21.4: off by 325 N·m |
| lock hold, RR | the same | RR -377.6 against -25.9: off by 352 N·m |
| lock hold per corner | solve RR's hold with RL's locked-case deceleration (5.372 instead of its own 5.445) | RR's hold moves by μ R f M h Δa / L ≈ 4.7 N·m against 1 |
| tipping bank | drop c_x (lever half_track) | off by 1.5e-2 rad (+x) and 1.6e-2 rad (-x) against 1.4e-3 |
| side of the lean | make `roll` unsigned (abs) | the positive bank's roll is not negative |
| signed bank | ignore the sign in bank_at | the negative bank's run banks toward +x too, so its roll is negative where positive is asserted |
| InnerWheel | treat InnerWheel as Centreline in full_lock_tangent | the inner wheel turns past 35 degrees |
| box car unchanged | none: a refactor's identity check | the baseline diff is the evidence |

The workers placement is asserted in T5b, on the 4x4; its mutation is there.

**Depends on:** nothing. Every other task depends on it.

## Brief: w-rest-drive-4x4 (T2a)

**Purpose.** Rows W0, W1.1 (W's own assertions), W1.2, W1.3, W1.4, W2 launch and spin, W2 drift, W2 traction on the 4x4; the comparison of W2.5, which already runs.

**DESIGN §4's rows** (60/4 is 60 Hz in 4 sub-steps; shipped is 240/8):
- "W0 axes, warm start | W's bounds (60/4)"
- "W1.1 rest | W's bounds; new: hub at site, frame at the placement offset, lean at most 0.02 degrees (§1) (60/4 and shipped)". The new bounds already run on the 4x4 (src/assets/classic_world_test.pmr:113-126, :151); this task adds W's own.
- "W1.2 ring-down, W1.3 sleep | W's bounds (60/4) | measured only: shipped | control: W1.3's unwoken motor"
- "W1.4 slope | W's bounds (60/4)"
- "W2 launch, constant drive | W's 8 % speed bound and squat (60/4); spin within 3 % of v / R (1/240) | measured only: spin at 60/4 | control: allowFastRotation off"
- "W2 drift, full throttle 9 s | always: step-rate: 0.5 degrees and 1 m (shipped) | replaced: W's 0.5 degrees and 1 m, (M) (60/4), then measured only at 60/4 | control: the same car centred, its shares reworked (measured)"
- "W2.5 road drop | new, step-rate: at most 10 mm coasting at 25 m/s (shipped) | measured only: 60/4"
- "W2 traction | W's [0.9, 1.02] of mu g (60/4) | measured only: 1 and 8 sub-steps"

**Observable criteria.** In the new src/assets/classic_w_rest_drive_test.pmr, the 4x4 is `classic_fixture::w_4x4`:
- W0: the four axes_fixture checks at 60/4.
- W1.1: `settles_at_rest` takes a config (it hard-codes Config.standard at rest_fixture:78); judged at 60/4 and at shipped. `sinks_with_sleep_off` and `load_matches_the_momentum` run on the 4x4 as W runs them.
- W1.2, W1.3: `rings_down` and `sleeps_and_wakes` take a config; judged at 60/4, Record mode at shipped. W1.3's unwoken-motor control is recorded.
- W1.4: holds_on_a_slope, rolls_down_a_slope at 60/4.
- W2 launch: `accelerates` judges the 8 % speed bound (along the car's instantaneous forward, `scenario_fixture::speed`) and the squat (T1's per-corner theory) at 60/4. It no longer judges drift; wheel_drive_test also calls `drives_straight_under(box car, Judge, Config.standard())`, so the box car keeps its 60/4 drift gate until T6.
- W2 spin: `spin_follows_the_road` (3 % at 240 Hz, with its coverage) and `clamps_without_fast_rotation` (recorded) on the 4x4.
- W2 drift: shipped is gated and 60/4 recorded already (step_rate_test:68, :84); nothing is added there. The centred control is built in the test: the chassis' centre x moved to the hubs' mean x in both `vehicle.chassis.centre` and `vehicle.spec.chassis.centre`, inertia unchanged, shares recomputed by `suspension::load_shares` from the real hubs and the tuning's minimum, hubs kept. A precondition asserts the shares sum to 1 within 1e-6 and balance on the moved centre, |Σ s_i hub_i.x - c_x| ≤ 2e-6 m. Derivation, from load_shares' arithmetic (rig.pmr:329-345): with no share at the minimum, the raw shares r_i = 1/4 + λ_x (x_i - m_x) + λ_z (z_i - m_z) sum to exactly 1, and Σ r_i (x_i - m_x) = (c_x - m_x) + λ_z C, C = Σ (x_i - m_x)(z_i - m_z). The moved centre is c_x = m_x, so the residual is λ_z C. λ_z = (c_z - m_z) / Σ (z_i - m_z)² = (0.0835 - 0.07) / 6.45 = 2.1e-3 per m; the rig refuses hubs whose sides differ by more than LIKE = 1e-4 m in |x| or whose axle's two differ by more in z (rig.pmr:130, 301-322), so |C| ≤ 4 × (1e-4 × 1.27 + 0.743 × 1e-4) = 8.0e-4 m², and λ_z |C| ≤ 1.7e-6 m. f32 rounding of four products near 0.25 × 0.743 and their sum adds about 1e-7 m: 1.8e-6, bounded by 2e-6. The sum: four f32 shares and three additions near 1 round by at most about 2.4e-7, bounded by 1e-6. A share at the minimum breaks the balance, and the precondition then fails, which is reported, not loosened. `straight_drive_report` is recorded at 60/4 and shipped, no bound.
- W2 traction: `is_limited_by_grip` takes a config; judged at 60/4 in [0.9, 1.02] of μ g; recorded at 60 Hz in 1 and 8 sub-steps.
- W2.5: no test is added. The comparison is filled from step_rate_test's figures.
- The comparison (P6) for W0, W1.1-W1.4, W2 launch, spin, drift, traction and W2.5.

**Files.** P8's T2a row. Must not touch anything else (P8).

**Disproofs, written before measuring.** Each W bound reused on the 4x4 is disproved by its assertion failing in Judge mode at its rate. Ring-down: a heave frequency more than 20 % (HERTZ_SHARE) from body_hertz at 60/4; the claim behind it is that skelly's shares balance on the centre (the lever rule), so heave decouples from pitch and roll and rings at the spring's own frequency. W2's 8 %: a worst |v - a t| / (a t) over 0.08 at 60/4; the 60/4 heading drift (5.84 degrees in step-rate's Evidence) is recorded beside it as a diagnosis, not a cause. Centred control: shares that do not balance on the moved centre.

**Assertion-to-mutation checklist.** One row per assertion label the new test reports; P10's rule 5 gives each scaled defect.

| assertion(s) | defect | expected failure |
|---|---|---|
| W0 steer towards -x | negate the steer command in the test (steer is clamped to [-1, 1], so -1 is a full left lock) | both front wheels roll toward +x |
| W0 inner turns more | swap the two front wheels' commanded steering angles in the test's commands | the lock's two angles differ (≈ 0.577 inner, 0.440 outer at 1.0, below), so the right turns less than the left |
| W0 front left and front right angle against the lock (`near`, STEER_WITHIN 0.05: 5 % of the wanted angle, axes_fixture.pmr:14, :39-40, scenario_fixture.pmr:739-741) | the wanted angles from `car::steering_angles(spec, 0.5)` instead of 1.0 | derived from car.pmr:129-139 with the rig's pinned lock 0.5 rad at the centreline (classic_rig_test.pmr:226; rig.pmr:136), L = 2.54 m, half track 0.743 m: tan 0.5 ≈ 0.5463; at 1.0, outer ≈ 0.440 rad (band [0.418, 0.463]), inner ≈ 0.577 (band [0.548, 0.606]); at 0.5, outer ≈ 0.248 (band [0.235, 0.260]), inner ≈ 0.289 (band [0.274, 0.303]). Each pair of bands is disjoint, so an angle that passed against 1.0's fails against 0.5's, on both wheels |
| W0 throttle moves +z; spins positive | negate each WheelCommand's spin_speed after `car::wheel_commands` (the throttle itself cannot: `command::clamped` takes it to [0, 1], so a negated throttle is no torque, which may pass or fail on noise) | the motors drive backward: the car moves toward -z and every wheel spins negative |
| W0 torque delivered by a steered wheel's motor (near 1.0, 0.05) | the torque in torque_delivered's denominator × 1.2 (f > 1.05/0.95 = 1.105) | a passing 1.05 becomes at most 0.875 |
| W1 rest: travel against sag; ring-down frequency (near, 0.2) | judge against a corner of a spec with body_hertz × 1.6 (f > 1.2/0.8 = 1.5); sag scales by 1/f² | both fail |
| W1 rest: loads sum to weight; resultant's load is weight | total mass × 1.6 in the reference | both fail |
| W1 rest: front axle's share; W1 load: front share rolling | the reference front share from the spec's unrounded centred share plus 0.05 (wider than the bound's width) | both fail |
| W1 rest (rest_fixture:83-113), the labels below | first, the physical defect: build the car 0.1 m above its placement. Conditional (P10.6): it fails a label only where the drop leaves its figure out of bounds; record each label's figure under it. For each label that holds, its named fallback, fixed now, applies instead | see each fallback |
| W1 rest: drift of the chassis' height ±0.005 | fallback: the readout + 0.011 (over the band's 0.010 width) | fails |
| W1 rest: axle furthest from square ≤ 0.005; tyre separation ≤ 0.005; hub off its line ≤ 0.001 | fallback: each readout + 0.0051, + 0.0051, + 0.0011 | each fails |
| W1 rest: worst window's momentum disagreement ≤ CLOSURE_BOUND 1e-5 | fallback: the readout + 1.1e-5 | fails |
| W1 rest: a wheel's load valid | fallback: the check reads `not state.load_valid` (an inverted condition) | every wheel whose load passed as valid fails |
| W1 rest: the resultant is available | fallback: the end sample's resultant marked unavailable before the judge, as the seam marks a step it cannot read | fails |
| W1 load (rolling, `load_matches_the_momentum`): the resultant's worst window's disagreement with the momentum ≤ CLOSURE_BOUND 1e-5 (rest_fixture:241) | in the rolling run only, the momentum readout `found.worst` + 1.1e-5 (a shift over the band's width, low end 0) | a passing disagreement of at least 0 reads at least 1.1e-5 |
| W1 load (rolling): every wheel's load valid (:246) | the judge reads `not summed.valid` (an inverted condition) | a passing true becomes false |
| W1 rest: the chassis touches no wheel | fallback: `chassis_on_a_wheel` read from the wheels' own ground contacts (every wheel bears on the ground at rest) | touched is true |
| W1 ring-down: the damping ratio (absolute ±0.15: `near` with DAMPING_BOUND / ratio) | the reference damping ratio + 0.31, a shift over the band's 0.30 width | every passing ratio falls under the shifted band |
| W1 ring-down furthest from rest | start the settle window at the drop | fails |
| W1 sleep: sleeps within 3 s | Config.never_sleeping | fails |
| W1 sleep: speed reached; woke | do not send the throttle | both fail |
| W1 slope: slip ≤ 0.05 m | no handbrake on the slope (handbrake 0) | the W car (rolling resistance 0) rolls down 15 degrees: about ½ g sin 15° (M / M_eff) t², tens of metres in 5 s |
| W1 slope: resultant available | mark one real sample's resultant unavailable inside the measured window (the sample half-way between `from` and the trace's end), in the test's copy of the trace before slope_window reads it. Not an empty window: slope_window starts `available` true (rest_fixture:411) and at_time returns the last sample for a start past the end (scenario_fixture:494-500), so an empty window stays available and divides the other readings by zero | `available` is false; the load and friction readings are unchanged but for that one sample |
| W1 slope: the two resultant terms (±slack) | the weight's parts from twice the slope | the normal term moves by cos 15° - cos 30° ≈ 0.0999004 of the weight, the friction term by sin 30° - sin 15° ≈ 0.2411810. Guaranteed where 2 × slack is under 0.0999004: compute slack from its inputs (slope_window's speeds/(g × 1) + 1e-5) and record it first; where it is not, the fallback is each term shifted by 2 × slack + 0.01, a fixed function of the independently defined allowance |
| W1.4 rolls down | theory's slope × 2 | the acceleration fails |
| W2 8 % speed error | drive acceleration from two driven wheels | fails |
| W2 squat | reverse the sign of the transfer in the test's reference; first compute theory's squat: the defect fails only where 2|θ| > the band, and if not, record that and choose a defect of more than the band | fails |
| W2 the car passes the spin clamp's speed | the clamp's speed from 100 × step_hz (1767 m/s at 60 Hz) | no car under a motor reaches it |
| W2 spin within 3 % at 240 Hz | judge against v / (1.1 R) | every reading is at least 6.7 % off |
| W2 spin coverage | read only every second sample | coverage fails |
| W2 traction [0.9, 1.02] | reference grip × 1.2 (f > 1.02/0.9) | a passing share falls into [0.75, 0.85] |
| W2 traction pitch ≤ 6 degrees | pitch read as the chassis forward's angle from the world's up instead of from the horizontal | a car pitched at most 6 degrees reads at least 84 |
| centred control: balance | keep the old shares with the moved centre | the old shares balance on the chassis' x, so it fails by about 24.5 mm against 2e-6 m |
| centred control: sum to 1 | scale the reworked shares by 1.01 (a normalisation defect) | the sum is 1.01 against 1e-6 |

**Depends on:** T1.

## Brief: w-brake-4x4 (T2b)

**Purpose.** Rows W3.1 to W3.4 on the 4x4, with W3.2's added gates.

**DESIGN §4's rows:**
- "W3.1 locked | W's bounds (60/4)"
- "W3.2 pedal | always: W's deceleration within 8 % (60/4); which wheel locks recorded | added: pedal at 0.8 of skelly's, with the precondition that the rear grip torque exceeds it: spin lag at most 0.2 (60/4) and 0.1 (shipped); full pedal (60/4 and shipped): the lighter rear's minimum spin ratio in [-0.05, 0.05], each other wheel's minimum spin ratio in [0.75, 1.1] | measured only: each wheel's maximum spin ratio | reason: the Goose 4x4's lighter rear locked at both rates: the car's, not the step's"
- "W3.3 handbrake | W's 12 % (60/4)"
- "W3.4 patch | W's bounds, patch 0.4, unchanged (60/4) | control: Box3D's default mixing"
Spin ratios are the signed ω R / v.

**The run, worked from the code.** brake_fixture: from 15 m/s (ROLL_SPEED), the pedal from t = 0, window PEDAL_FROM 0.3 s to PEDAL_TO 2.5 s. M = 1687.0 kg, I = 1.870313 kg m², M_eff = M + 4 I / R² = 1740.2 kg, h = 0.647794 m, L = 2.54 m, μ = 0.775. Static rear loads: RL (the lighter, +x) 3968.0 N, RR 4224.2 N; stiffness shares of the rear transfer: RL 0.4833, RR 0.5167.
- Full pedal: a = 3500 / (0.375 × 1740.2) = 5.363 m/s²; 1.59 m/s left at 2.5 s, so the car still moves through the window. Axle transfer 2307.6 N. Loads RL 2852.8 N, RR 3031.8 N; grip torque RL 829.1, RR 881.1 N·m against a road torque 850 - I a / R = 823.25 N·m.
- 0.8 pedal: a = 4.291 m/s²; transfer 1846.1 N; RL 3075.8 N, grip 893.9 N·m against the commanded 0.8 × 850 = 680 N·m (the precondition, +31.5 %) and against the road torque 680 - 21.4 = 658.6 N·m (the rolling margin, +35.7 %, a diagnostic); RR 3270.3 N, grip 950.4 N·m (+39.8 % over 680; margin +44.3 %). Fronts, a diagnostic: FL 4943.4 N, grip 1436.7 N·m, FR 5259.9 N, 1528.7 N·m, against 0.8 × 900 = 720 N·m.
- Masses: M = M_c + 4 m_w with m_w the rig's vehicle.spec.tyre.mass_kg (26.6 in golden), I its spin inertia; static loads (sprung_kg + m_w) g.

**What theory can and cannot say.** A steady-state model with the transfer split by stiffness gives, at full pedal: RL rolling margin +0.7 %, RR +7.0 %. Each rear's locked case is solved on its own, that corner the only one locked: RL locked alone, a = 5.372 m/s², RL's friction torque is 828.6 N·m under its 850 N·m brake, so a locked lighter rear stays locked (hold +21.4 N·m); RR locked alone, a = 5.445 m/s² (a locked corner's friction is not the rolling brake it replaces, so the deceleration differs from RL's case), RR's friction would be 875.9 N·m over 850, so the heavier rear cannot stay locked (hold -25.9 N·m). Whether the lighter rear starts to lock is not settled by theory: its +0.7 % is inside the model's approximation (the pitch transient alone overshoots the transfer by a few per cent, which takes on the order of 15 N·m off RL's grip). The run decides it; a miss is reported as P9 says, with no claim about its cause.

**Observable criteria.** In the new src/assets/classic_w_brake_test.pmr, the 4x4 is `classic_fixture::w_4x4`:
- W3.1 locks_and_slides, W3.3 brakes_by_the_handbrake, W3.4 brakes_on_a_patch (patch 0.4, default-mixing control recorded): W's bounds at 60/4.
- W3.2, W's: `brakes_by_the_pedal` at 60/4 with all it holds today: deceleration within 8 %; the directional check (front share of the suspension estimates over the static share, :296-300); the one-sub-step contact-load check within the omitted terms (:301-315); the margin and spin records; the fine run's front coverage and front spin error at most 0.03 (:328-329). Which wheel locks is recorded.
- Preconditions, computed on the unmodified vehicle before each added run and asserted (P10 rule 7):
  - 0.8 pedal, DESIGN's own: for each rear, the grip torque exceeds the commanded pedal torque, `theory_fixture::rear_grip_torque(vehicle, place, 0.8, g)` > 0.8 × rear pedal_brake_nm. The rolling margin `rear_brake_margin(vehicle, place, 0.8, g)` is recorded beside it as a diagnostic, not asserted: it compares the grip with the road torque, which is the commanded torque less the spin term, and so is not DESIGN's condition.
  - Full pedal, three: (a) the heavier rear's `rear_brake_margin` at 1.0 over 0; (b) the heavier rear's `rear_lock_hold` at 1.0 under 0; (c) the lighter rear's `rear_lock_hold` at 1.0 over 0. The lighter rear is the rear corner of the smaller `mount.share`, read from the vehicle (RL on this 4x4).
- W3.2 added, at 60/4 and at shipped (built with `step_rate_fixture::config_at(step_rate::CHOSEN)`, not the fixture's 240/4 fine run):
  - 0.8 pedal: each of the four wheels' spin lag 1 - ω R / v at most 0.2 (60/4) and 0.1 (shipped), over the window. DESIGN §4 does not restrict the gate to an axle, and Goose's gate reads both (brake_tests.goose:121-135 on main).
  - Full pedal: the lighter rear's minimum signed ratio in [-0.05, 0.05]; each other wheel's minimum in [0.75, 1.1]; each wheel's maximum recorded.
- Window and coverage for every added run: the window is the ticks from 0.3 s to 2.5 s inclusive, counted from the rate, not from the samples found: ticks 18 to 150 at 60 Hz (133) and 72 to 600 at 240 Hz (529). For each wheel, each tick has exactly one finite signed reading ω R / v, with v = `scenario_fixture::speed` over 0. The count is asserted equal to 133 or 529 per wheel; `scenario_fixture::coverage`'s 90 % is not used for these gates.
- The comparison (P6) for W3.1-W3.4. Goose: D-2DG5BJ2GEKOAFV5T records the Goose lighter rear locking at both rates.

**Files.** P8's T2b row. theory_fixture is T1's: if rear_grip_torque, rear_brake_margin or rear_lock_hold fall short, report to the lead. The three precondition defects below are put in theory_fixture.pmr temporarily, under P10 rule 8: reverted after each run, never committed; T2b commits no edit to theory_fixture.

**Disproofs, written before measuring.** 0.8 pedal: any wheel's lag over 0.2 (60/4) or 0.1 (shipped) with the precondition holding. Full pedal: the lighter rear's minimum outside [-0.05, 0.05], or any other wheel's outside [0.75, 1.1], at either rate. Coverage: any wheel whose count differs from 133 or 529. A precondition that fails makes its gate vacuous: it is reported, never passed.

**Assertion-to-mutation checklist.**

| assertion | defect | expected failure |
|---|---|---|
| 0.8 rear lag ≤ 0.2 / 0.1 | the rear wheels' spin sign flipped in the lag's readout only, on the valid trace (a sign defect of the reading) | a passing ratio ω R / v of at least 0.8 reads at most -0.8, a lag of at least 1.8 |
| 0.8 front lag ≤ 0.2 / 0.1 | the front wheels' spin sign flipped in the lag's readout only, on the valid trace. Not a physical front lock: with both fronts sliding and the rears at 680 N·m the steady model gives a ≈ 7.3 m/s², and the car would stop near 2.05 s, before the window's 2.5 s end, failing the coverage and positive-speed preconditions instead | as above, a lag of at least 1.8 on each front |
| 0.8 precondition, grip > commanded | μ × 0.5 in rear_grip_torque | RL 447.0 and RR 475.2 N·m, under 680 |
| full-pedal precondition (a), heavier rear's margin > 0 | in rear_brake_margin, the corner takes its axle's whole transfer instead of its stiffness share of it | RR: load 1916.6 N, grip 557.0 against a road torque 823.25 N·m, margin -32.3 % |
| full-pedal precondition (b), heavier rear's hold < 0 | in rear_lock_hold, the same: the locked corner takes the axle's whole transfer (f = 1) | RR locked alone: a = 5.019 m/s², load 2064.8 N, hold +249.9 N·m |
| full-pedal precondition (c), lighter rear's hold > 0 | in rear_lock_hold, the locked corner's load without its transfer | RL: hold -303.2 N·m |
| lighter rear upper 0.05 | the lighter rear's ratio readout + 0.11 (a shift over the band's 0.10 width) | a passing minimum of at least -0.05 reads at least 0.06 |
| lighter rear lower -0.05 | the lighter rear's ratio readout - 0.11 | a passing minimum of at most 0.05 reads at most -0.06 |
| others' floor 0.75, the heavier rear and both fronts | R × 0.5 in the ratio of the three wheels that do not lock (a radius defect in the readout) | a passing minimum of at most 1.1 reads at most 0.55, under 0.75, on each of the three |
| others' ceiling 1.1, the same three | ratio computed with 1.5 R (f > 1.1/0.75) | every passing minimum of at least 0.75 reads at least 1.125 |
| coverage 133 / 529 | skip one sample in sixty; separately, end the run at 2.0 s | both fail the count |
| W's 8 % | theory's deceleration from the front brakes only: the reference shrinks by 1800 / 3500 (f = 3500 / 1800 ≈ 1.94 > 1.08/0.92) | the measured over the reference grows: a passing figure of at least 0.92 of the true reference reads at least 0.92 × 3500 / 1800 ≈ 1.79 of the defective one, over 1.08 |
| every step's estimates valid and positive | count `used` over every second step only | used is about half of steps |
| directional front share over static | reference: the static share + 0.5 | over 1, which no share of positive estimates reaches |
| one-sub-step contact load (± the omitted terms' allowance) | M h a / L with h × 2 | shifts the reference by the transfer's share, about 0.139 of the weight; guaranteed where 2 × allowance is under that: record the allowance first, and where it is not, shift by 2 × allowance + 0.01 instead |
| fine run: front coverage; front spin error 0.03 | read every second sample; judge against 1.1 R | both fail |
| W3.1, W3.3, W3.4 assertions not listed below | one row per label (brake_fixture's W3.1 stopping distance, coverage, surface, heading, lateral, dive, run length, distance after; W3.3 coverage, surface, contact load, heading; W3.4 window, coverage, surface), each with a defect by P10's rule 5 | each fails |
| W3.3 deceleration (near, HANDBRAKE_SHARE 0.12; brake_fixture:353) | the predicted deceleration × 2 (f = 2 > 1.12/0.88 = 1.27) | a passing figure of at most 1.12 a reads at most 0.56 of the doubled reference |
| W3.3 front wheels' spin error at 240 Hz ≤ 0.03 (:379) | the W3.2 fine-run front-spin defect: judged against 1.1 R | a passing ratio within [0.97, 1.03] reads within [1.067, 1.133]: an error of at least 0.067 |
| W3.4 deceleration on the patch (near, PATCH_SHARE 0.12; :533) | the reference patch_mu × g × 2 | as W3.3's: at most 0.56 of the reference |
| W3.4 deceleration in the half second after the deadline (near, RECOVERY_SHARE 0.12; :551) | the reference pedal × 2 in this judge only | at most 0.56 of the reference; `held` is unaffected |
| W3.4 the far slab holds all four wheels (`held`, :549) | `from_arrival` asked of an extra shape created only after the trace has been collected (so it cannot change any contact), passing its id instead of `crossed.slabs.after`; not a displaced copy of the ground slab, whose 400 m lateral half-width (scenario_fixture.pmr:199-201) would still lie under the car | no sample can name a shape created after it: samples 0, held false |
| W3.4 the pedal's deceleration is back by the deadline (`slows_by`, :550) | in the `slows_by` call only, the deadline passed as `after.first + WINDOW_STEPS - 1`, so `slows_by`'s window range (span.first .. deadline - WINDOW_STEPS + 1) is empty | slows_by returns false while held stays true |

**Depends on:** T1.

## Brief: w-bump-landing-4x4 (T3)

**Purpose.** Rows W6 run 1, the new W6 ridge at 6 m/s, W6.1 with the matched flat coast, W6.3 and W8 on the 4x4; the comparison of W6 run 2, which already runs.

**DESIGN §4's rows:**
- "W6 run 1, 0.10 m ridge at 3 m/s | W's bounds (60/4); W's structural checks at every rate run | added: largest lean at most 30 degrees (60/4)"
- "W6, 0.20 m ridge at 6 m/s | added: new run: largest lean at most 30 degrees (60/4) | measured only: stop not reached (W) | reason: Goose gated it at 60 Hz"
- "W6 run 2, 0.20 m ridge at 15 m/s | W's bounds (60/4), which the 4x4 meets but for the stroke's end: +31.7 mm past it against the 30 mm give, a tracked exception pinned in (30, 35] mm …; step-rate (shipped): the structure, overshoot at most 30 mm and largest lean at most 30 degrees, the stop not required to be reached | measured only: lean at 60/4"
- "W6.1 speed after the small ridge | W's: speed after at most 1.01 of before (60/4); speed lost recorded | added: speed when both rear tyres clear the ridge over the same car's speed coasting as far on flat ground, in [0.6, 1.0] (60/4) | measured only: the same at shipped | control: the matched flat coast"
- "W6.3 crossed ground, 0.06 m slabs | W's: every wheel keeps at least 10 % of its static load (M), tilt under 6 degrees (60/4) | measured only: 0.15 m run"
- "W8 landing | W's bounds and its whole diagnostic matrix: sub-steps 2 and 4 gated, 8 recorded, constraint hertz recorded (60 Hz); step-rate: no tyre centre below R - 0.05 m at the shipped rate, at every drop" (the shipped part already runs in holds_every_gate).

**Observable criteria.** In the new src/assets/classic_w_bump_landing_test.pmr, the 4x4 is `classic_fixture::w_4x4`:
- Rest clearance, first, in a test with no physics: placement_offset + the lowest chassis box corner's y in the chassis frame, recorded. If it is under 0.20 m, write in Evidence before running that W6.1's 0.10 m clearance over the 0.10 m ridge is at risk. It is a risk, not an impossibility: the chassis rises as the wheels climb the ridge, and `least_clearance` (bump_fixture:115-145) reads the tub over the ridge as it is.
- W6 run 1: `takes_a_ridge_at_a_walk` takes a config. At 60/4: W's bounds, and the largest lean at most 30 degrees. At shipped: the structural checks judged (the wheels meet the ridge, every state finite, the chassis touches no wheel, the hubs back on their lines), the rest recorded.
- W6.1 at 60/4: W's speed at the end over before at most 1.01; the least clearance by `Underside.of`, at least CLEARANCE_LEAST (0.10 m), no sag subtracted. Added:
  - the clearing sample is the first sample at which both rear hubs' z less R is past the ridge's far edge (LOW_NEAR + RIDGE_LENGTH); its existence is asserted;
  - the matched flat coast is the same car, config and start speed on flat ground; its sample is the first whose displacement from its own start reaches the ridge run's displacement at the clearing sample; its existence is asserted;
  - the ratio of the two speeds is in [0.6, 1.0]. At shipped the ratio is recorded and both existence checks judged.
- The 0.20 m ridge at 6 m/s at 60/4: new constants for the approach and the run, each derived in its comment before running: approach = 6 m/s × SETTLED_BY_HIGH plus a written margin to arrive settled; run = the approach time + a crossing time at the nominal 6 m/s ((wheelbase + RIDGE_LENGTH + 2R) / 6, about 0.68 s) + SETTLE_SECONDS + a written margin. An assertion checks the trace reaches `trace[crossing.last].time + SETTLE_SECONDS` (lateral_fixture::index_at silently returns the last sample otherwise). If it does not, the run's length is a harness defect: lengthen it only by a new written derivation of why the car is slower than nominal. The largest lean at most 30 degrees and the structure are judged; "stop not reached" is recorded.
- W6.3 at 60/4: every wheel at least 10 % of its static load, tilt under 6 degrees; the 0.15 m run recorded. bump_fixture exposes `static_load(vehicle, place, gravity)` = (car::corner(…).sprung_kg + m_w) g; a test asserts it equals (golden chassisLoadShare × M_c + m_w) g per corner within 1.1e-4 relative (shares 1e-5 absolute over a corner share near 0.25 is 4e-5; mass 0.1 kg is 6e-5). Worked: FL 4050.6, FR 4306.7, RL 3968.0, RR 4224.2 N.
- W8: `lands_from` at 60 Hz for each of HEIGHTS: 2 and 4 sub-steps every bound judged; 8 (labelled "… 8 sub-steps (control)") every bound but sink judged, sink recorded; tub clearance, past the stop and off-line peak judged only under TUB_MAY_TOUCH_FROM 1.0 m (landing_fixture:130-134); constraint_hertz_is_recorded (labels "W8 drop ${HEIGHTS[2]} m, constraint hertz ${hertz}", :221). Labels are matched with their numbers read as numbers, not a typed float spelling.
- The comparison (P6) for W6 run 1, the 6 m/s ridge, W6.1, W6.3, W8, and W6 run 2 (the 4x4's +31.7 mm from step_rate_test's figures). Goose's W6.1 definition: bump_tests.goose:191-224.

**Files.** P8's T3 row. Run 2's judges (judge_the_structure, judge_the_pinned_miss) and its pin in step_rate_test stay as they are.

**Disproofs, written before measuring.** W6.1: a ratio under 0.6 or over 1.0 at 60/4 with both existence checks holding (a miss under 0.6: P9, then Q-O1). Clearance under 0.10 m. 6 m/s: a lean over 30 degrees (a regression from Goose, which gated it at 60 Hz). W6.3: a static_load off its oracle; a wheel under 10 %. W8: any judged bound missed.

**Assertion-to-mutation checklist.**

| assertion | defect | expected failure |
|---|---|---|
| rear tyres clear | far edge read as LOW_NEAR + RIDGE_LENGTH + 100 m | not found |
| flat coast reaches the distance | the flat run's length cut to d / (2 v0) seconds, d the ridge run's displacement at the clearing sample: a coast at rolling resistance 0 never exceeds its start speed v0, so it covers at most d / 2 | not found |
| W6.1 ratio ≤ 1.0 | the flat coast's speed read × 0.5 at its matched sample (a readout defect; the run and its distance are untouched, so the existence check still holds) | a passing ratio of at least 0.6 becomes at least 1.2 |
| W6.1 ratio ≥ 0.6 | the ridge run's speed at the clearing sample read × 0.5 | a passing ratio of at most 1.0 becomes at most 0.5 |
| W's 1.01 (after over before, band [0, 1.01]) | "after" read as after + 1.02 × before (two samples summed: a shift over the band's width) | the share is at least 1.02 |
| clearance ≥ 0.10 | ridge height read as 10 m in least_clearance | the tub, whose lowest point stands under 2 m, reads under 0 |
| 6 m/s coverage | the coverage target read as `trace[crossing.last].time + 10 × SETTLE_SECONDS` (20 s past the crossing, beyond any run derived above) | the coverage assertion fails, the crossing itself untouched |
| run 1 lean ≤ 30 and 6 m/s lean ≤ 30 | lean read off the chassis' forward instead of its up | a car whose up is within 30 degrees of the vertical has its forward at least 60 from it |
| structure: wheels meet the ridge | ridge moved 20 m along x | no wheel touches its shape; `Crossing.of` (bump_fixture:50) finds none |
| structure: finite | append a sample with a NaN to the judged trace | fails |
| structure: no wheel contact | judge `chassis_on_a_wheel` negated | a passing check fails |
| structure: hubs on their lines (≤ LINE_HELD 5 mm) | the off-line reading + 0.006 m (a shift over the band's width) | at least 6 mm |
| W6.3 static_load oracle | static_load through `Corner.derive` (centred shares) | off by about 3.3 % against 1.1e-4 |
| W6.3 the reference run is the diagonal crossing, `is_clean(counted)` (bump_fixture:665) | in the one-sub-step run only, `Occupancy.of` given a Steps whose two shapes are the ground's (a step-shape association defect) | at the reference sample, by SETTLED_BY, every wheel bears on the ground, so `reference_clear` is false and is_clean(counted) fails; `seen` is untouched, so the next check is unaffected |
| W6.3 the shipped run is the same crossing, `is_clean(seen)` (:666) | the same defect in the shipped run's `Occupancy.of` only | is_clean(seen) fails; counted untouched |
| W6.3 least share ≥ LOAD_KEPT 0.10 | each contact load's sign reversed in `Shares.of` (a sign defect) | a passing least share of at least 0.10 means every share of every wheel over the crossing was at least 0.10; reversed, every share is at most -0.10, so the least is too. (The earlier "the loads sum to the weight on average" argument is withdrawn: it does not hold over a finite window with changing vertical momentum, nor would it bound each wheel) |
| W6.3 tilt < 6 | tilt read off the chassis' forward instead of its up | at least 84 |
| W8 at 2, 4 and 8 sub-steps, each label (`${label}` is "W8 drop ${height} m, ${sub_steps} sub-steps", with " (control)" appended at 8, landing_fixture.pmr:157-162; the tub clearance, past-the-stop and off-line-peak labels exist only for heights under TUB_MAY_TOUCH_FROM 1.0, :130-134, so their rows apply to those heights alone) | finite: append a NaN sample. Upward share ≤ 1.05: peak_up + 1.06 × impact speed. Rest height ±0.01: + 0.021 m. Rest speed ≤ 0.02: + 0.021 m/s. Pitch and roll ≤ 0.5 degrees: each read off the chassis' forward (pitch) or right (roll) axis' angle from the world's up instead of from the horizontal, at least 89.5. Off-line at rest ≤ 5 mm: + 0.006 m. Sink ≤ 0.05 (2 and 4 only): + 0.051 m. Tub clearance ≥ 0.03: the ground's top read as 10 m. Past the stop ≤ 0.03: + 0.031 m. Off-line peak ≤ 0.03: + 0.031 m | each judged label fails at each sub-step count that judges it; at 8 sub-steps the sink is recorded and its defect changes no verdict, which is the check that 8 does not judge it |
| W6 run 1 at 60/4 and the structural ones at shipped: hub rise most and least [0.085, 0.115] | the rise read × 1.4 (f > 0.115/0.085 = 1.35) | a passing rise becomes at least 0.119 |
| W6 run 1: travel past static ≤ 0.115 (low end -1) | + 1.116 m (rule 5's shift) | fails |
| W6 run 1: front sides, rear sides ≤ 0.005; axles ≤ 0.03 | + 0.006 m; + 0.031 m | each fails |
| W6 run 1: pitch ≤ 4 | pitch read as the forward's angle from the world's up | at least 86 |
| W6 run 1: settled height ≤ 0.01; rate ≤ 0.02; crossings ≤ 3 | + 0.011 m; + 0.021 m/s; + 4 crossings | each fails |

**Depends on:** T1.

## Brief: w-turn-grip-4x4 (T4)

**Purpose.** Rows W5, W7.1 and W7.2 on the 4x4, with W7.2's matched unswitched control and DESIGN's patch rule. This task owns the milestone PLAN line if the rule moves the patch.

**DESIGN §4's rows and rule:**
- "W5 steering and limit | W's bounds (60/4) | control: parallel steering"
- "W7.1 patch mid-corner | W's windows and bounds, patch 0.4 unless the rule below moves it (60/4)"
- "W7.2 friction switched in time | W's: the next step's contacts use the new friction (60/4); new: the unswitched run matches it bit for bit up to the switch | control: the unswitched run | reason: the patch rule below reads it"
- DESIGN:125, verbatim: "With mu_tyre = 0.775 (the mean, unrounded) and g = 9.81, the requirement is 1.1 x 0.775 x mu_patch x 9.81: 3.345 m/s2 at 0.4, 2.927 m/s2 at 0.35. If the control exceeds the 0.4 requirement, W7 keeps 0.4. If not, and it exceeds the 0.35 requirement, W7 (both its scenarios) moves to 0.35 on the owner's word (Q10) and the milestone PLAN's line moves with it. If it exceeds neither, the patch is not moved again by rule: the task stops for diagnosis. W3.4's patch stays 0.4 in every case." The control is read from switch + 0.3 s to switch + 1.5 s (Goose's SETTLING, grip_tests.goose:34, :176); W's switched window stays 0.2-1.0 s after the switch.

**Observable criteria.** In the new src/assets/classic_w_turn_grip_test.pmr, the 4x4 is `classic_fixture::w_4x4`:
- W5 (locks_at_standstill, follows_the_bicycle, slides_at_the_limit) and W7.1 (crosses_a_patch): W's bounds at 60/4, judged, no pin. The fixtures take the expectation as an argument; wheel_turn_test and wheel_grip_change_test keep the box car's known_to_miss (0.614, 0.782) until T6. W5.3's normal judge for the 4x4 is `within` over [REACH_LOW 0.8, GRIP_SLACK 1.05] of reach.inward / (grip × reach.normal).
- W7.2: `loses_grip_at_a_set_time` keeps W's assertions, its switched window and its next-step grip (≤ 1.05 of the new friction's, the step after and the six after). It gains the unswitched control: the same world, car and commands, no friction change, run to at least switch + 1.5 s; the trace's reaching that time is asserted.
  - Prefix: every sample from the first through the switch sample is equal in both runs, with scenario_fixture's bit comparison (T1). The fields: time, at, turn, velocity, spin; per wheel hub, velocity, travel, off_line, angular_separation, spin_speed, pitch_speed, steering_angle, load_estimate, load_valid, penetration, grounded, grounds, and the first `grounds` entries of `ground` mapped to a role (the run's ground shape, the patch shape, other), entries past `grounds` not compared; resultant.available, .load, .friction; chassis_on_a_wheel; contact_loads; contact_reference. Shape ids differ between worlds and are compared only by role.
  - Control figure: the mean lateral acceleration of the unswitched run over [switch + 0.3, switch + 1.5] s by lateral_fixture's inward acceleration, with that window's `readable` asserted.
- The patch rule in code, no rounded figure typed in: threshold(μ_patch) = 1.1 × car_spec::tyre_friction(&spec) × μ_patch × scenario.gravity. The test prints the control figure, both thresholds and the outcome.
  - The chosen patch is a named constant of the 4x4 test. The test asserts the rule's outcome equals it, and that both W7 runs' read-back ground friction equals it.
  - Above threshold(0.4): 0.4. Above threshold(0.35) only: 0.35 for both W7 scenarios on the 4x4, and .work/milestone/U-OTZ33ADLNWQZB23E-physics-and-vehicles/PLAN.md:122 moves in the same PR; the box car keeps 0.4 until T6. Above neither: stop, record, report to the lead.
  - W3.4's patch stays 0.4; brake_fixture is T2b's.
- Backlog: B-QLEIBHNCT5GDXGXW and B-2JWDYYZF2FYR6WIU restated with the 4x4's result; B-2JWDYYZF2FYR6WIU is gated on the owner (tyre or W7 bound).
- The comparison (P6) for W5, W7.1, W7.2.

**Files.** P8's T4 row and the two backlog items. lateral_fixture is read, not edited.

**Disproofs, written before measuring.** W5 and W7.1: a W bound failing at 60/4 (P9, then Q-O2). Prefix: any compared field of any sample through the switch differing. Control: a figure at or under threshold(0.35), the rule's third outcome. Next step: more than 1.05 of the new friction's grip.

**Assertion-to-mutation checklist.**

| assertion | defect | expected failure |
|---|---|---|
| prefix equality | start the control 1e-3 m/s faster | its velocity differs from the first sample |
| prefix: role mapping | in the control only, map the ground shape to the role `other` | fails at the first grounded sample (W7.2's one ground is under every wheel from the start). Raw ShapeIds are not the defect: two worlds made one after the other may reuse the same ids, so comparing them need not fail |
| control covers switch + 1.5 s | run the control to switch + 1.0 s | fails |
| control window readable | the window's chassis contacts read from the wheels' ground contacts (every wheel bears on the ground) | readable is false |
| patch choice equals the rule | set the constant to the other patch | the rule gives one of the two, or stops the task before this assertion |
| read-back frictions equal the choice | set one run's patch to 0.5 | 0.5 differs from 0.4 and from 0.35 |
| W7 variant: the ground's friction reads back as set (< 1e-6) | set it to PATCH_FRICTION + 1e-3 | off by 1e-3 |
| W7 variant: chassis touches nothing in any measured window | the chassis contacts read from the wheels' | readable is false |
| next step ≤ 1.05 | set the friction one step after the switch | conditional: it fails where the grip the control uses at that step, against the new friction, is over 1.05; record that figure from the control first (it is the same run up to the switch). Where it is not over 1.05, the fallback is the readout + 1.06 (rule 5) |
| six steps ≤ 1.05 | set the friction seven steps after the switch, so all six run on the old friction | conditional as above, on the control's six-step figure; the same fallback |
| switched window share [0.8, 1.2] | reference limit × 1.6 (f > 1.2/0.8 = 1.5) | a passing share falls to at most 0.75 |
| W7 variant roll ≤ 12 | roll read as the right axis' angle from the world's up instead of from the horizontal | a car rolled at most 12 degrees reads at least 78 |
| W5.1 inner wheel's angle at 0.5 s and at the end (± LOCK_WITHIN_DEGREES 1) | the inner lock's reference + 2.1 degrees | a shift over the band's 2-degree width: both fail |
| W5.1 displacement ≤ 0.02 | the start position read 0.03 m off along x (a frame-origin defect) | the furthest displacement includes the first sample, which then reads 0.03 |
| W5.2 window holds every step | the expected count from 2 × step_hz | the count differs |
| W5.2 follows the bicycle (near, 0.08) | theory's curvature from 1.2 × the lock tangent (f > 1.08/0.92 = 1.174) | fails |
| W5.2 turns -x; rolls outward | negate the steer | the mirrored turn yaws positive and rolls the other way: both fail |
| W5.3 chassis touches nothing | the chassis contacts read from the wheels' | readable is false |
| W5.3 friction scan ≤ 1.05 | reference grip × 0.5 in `Scan.over` only | `scan.grip` is the magnitude of the window's summed friction impulse over grip × normal impulse (lateral_fixture:94-114), not the reach judge's projected inward share (turn_fixture:143-152), so the reach judge decides nothing here. Record `scan.grip` from the unmodified run first: where it exceeds 0.525 (= 1.05 / 2), halving the reference doubles it past 1.05 and it fails. Otherwise the fallback, fixed now: the readout + 1.06 |
| W5.3 normal judge [0.8, 1.05] | reference grip × 1.4 (f > 1.05/0.8 = 1.31) | the share falls to at most 0.75 |
| W5.3 outward roll (near, 0.4) | the springs' roll reference × 2.5 (f > 1.4/0.6 = 2.33) | fails |
| W5.3 tilt < 20 | tilt read off the forward | a car tilted at most 20 degrees reads at least 70 |
| W7.1 found: all four wheels on the patch | patch moved 50 m along x | no wheel ever bears on it |
| W7.1 recovered: the last wheel left and a full second follows | the recovery's second read as 100 s | the 9 s run cannot hold it |
| W7.1 before: on the ground around the patch for six steps | the before window required to be 600 steps | the run has no such window |
| W7.1 chassis touches nothing in any window | the chassis contacts read from the wheels' | readable is false |
| W7.1 before: share of the bicycle [0.7, 1.05] | curvature reference × 1.6 (f > 1.05/0.7 = 1.5) | at most 0.66 |
| W7.1 on: window length ≥ 0.3 s | the on window read from on_first to on_first | 0 s |
| W7.1 on: share of the patch's limit [0.8, 1.2] (the 4x4's judge, not known_to_miss) | limit × 1.6 | at most 0.75 |
| W7.1 on: six-step scan ≤ 1.2 | patch_limit × 0.5 in the scan's share only | a whole-window mean does not prove any six-step window reaches it, so the on-share decides nothing here. Record `scan.inward / patch_limit` from the unmodified run first: where it exceeds 0.6 (= 1.2 / 2), halving the denominator doubles it past 1.2 and it fails. Otherwise the fallback, fixed now: the readout + 1.21 |
| W7.1 exit: peak yaw over steady ≤ 1.5 | the readout + 1.51 (rule 5: the band's low end is 0 and the peak has no guaranteed floor) | fails |
| W7.1 greatest roll ≤ 12 | roll read as the right axis' angle from the world's up | at least 78 |
| W7.1 side-slip at the end ≤ 5 | slip angle read against the chassis' right instead of its forward | a slip of at most 5 degrees reads at least 85 |
| W7.1 greatest angular velocity ≤ 3 rad/s | the readout + 3.01 (rule 5) | fails |

**Depends on:** T1.

## Brief: w-obstacle-4x4 (T5a)

**Purpose.** Rows W11.1 to W11.3 on the 4x4, with every added and replaced gate.

**DESIGN §4's rows:**
- "W11.1 wall, 0.05 m at 25 m/s | W's: with continuous collision no body beyond the far face (60/4) | added: the control's failure shown: with continuous off the chassis passes the far face by more than 0.1 m and the tyres do not (60/4) | control: continuous off (W's, recorded) | reason: a control must show the failure it guards against"
- "W11.2 strip, 0.02 m at 25 m/s | W's: crossed and finite (60/4 and shipped) | added: speed after the strip over the approach in [0.8, 1.05] (shipped) | measured only: the share at 60/4 | control: continuous off (W's, recorded)"
- "W11.3 step, 0.25 m at 8 m/s, production | W's, with continuous on: finite, no tyre more than 0.05 m inside (60/4) | replaced: W's "climbed or stopped" (continuous on), then: climbs, hangs with the fronts on top, stands within 0.5 m of the face, or rebounds, each ending at rest facing forward, thrown back at most 0.15 of the approach speed and rolled back no further than (0.15 v)^2 / (2 a), a the rolling deceleration at 0.015 over the effective mass; chassis lean at the end at most 30 degrees (60/4, continuous on and off) | measured only: with continuous off, the deepest a tyre sinks | control: continuous off (W's, recorded, diagnostic)"

**Observable criteria.** In the new src/assets/classic_w_obstacle_test.pmr. W11.3 runs `classic_fixture::the_4x4` (production); W11.1 and W11.2 run `w_4x4`.
- W11.1 at 60/4: continuous on, W's bounds. Continuous off: the chassis' furthest reach past the far face is over 0.1 m, strictly, and the tyres' furthest reach is not past it; both reach figures recorded.
- W11.2: crossed and finite at 60/4 and shipped; speed after over approach in [0.8, 1.05] at shipped, recorded at 60/4; continuous-off control recorded.
- W11.3, on two runs, continuous on and off:
  - Preconditions on both runs: every state finite; the car reached the step (`met.reached`); the car touched it: some sample in which a wheel's ground names the step's shape (`scenario_fixture::any_wheel_on`).
  - A precondition derived before measuring: STEP_SECONDS ≥ the arrival time + 0.15 v / a + STOP_WINDOW, a = r g M / M_eff from the vehicle's own r and spec. Worked: a = 0.1427 m/s², 0.15 × 8 / a = 8.4 s; with an arrival of about 2.5 s and STOP_WINDOW 2 s, 12.9 s ≤ 14 s.
  - A pure function classifies the last sample, in order, the first that holds. A wheel is on top when its hub is over the step and past its near face, as Goose's is (obstacle_tests.goose:192 on main): hub.y > STEP_HEIGHT + 0.9 R, |hub.x| < the step's half width, hub.z > WALL_AT (the near face) and hub.z < WALL_AT + 2 × STEP_DEPTH (the far face). Without the near-face term a wheel lifted short of the step would count as on top.
    1. climbed: all four wheels on top;
    2. hung: both fronts on top, both rear hubs short of the face (hub.z < WALL_AT), neither rear on top;
    3. arrested: none on top, the chassis' front f (past the face) with -0.5 < f < 0.1;
    4. rebounded: none on top, f ≤ -0.5;
    5. none: anything else (for example, none on top and f ≥ 0.1, or one front on top only).
    Rebound excludes arrest by construction. A table test of the function, on hand-built samples, has these rows:
    - climbed: four hubs on top;
    - hung: both fronts on top, both rears at hub.z = WALL_AT - 1;
    - near face: both front hubs above the height and inside the width but at hub.z = WALL_AT - 0.1, rears on the ground short of the face, f = -0.2: arrested, not hung;
    - arrested: none on top, f = -0.2;
    - the boundary: none on top, f = -0.5 exactly (representable in f32): rebounded;
    - rebounded: none on top, f = -3;
    - none: none on top, f = +0.3;
    - none, partly on: one front on top, the other front and both rears short of the face, f = -3.
  - The run's outcome is not "none", and every outcome must also hold:
    - at rest: the full velocity magnitude under STOP_SPEED (0.025 m/s) for all of the last STOP_WINDOW (2 s) (obstacle_fixture:34-35, 189-199), stricter than Goose's 1 s under 0.05;
    - facing forward: |heading| strictly under 15 degrees (Goose's HEADING_TOLERANCE);
    - thrown back: the fastest backward speed (-velocity.z) over the whole trace at most 0.15 × 8 m/s;
    - rolled back: the furthest forward z less any later z, over the whole trace, at most (0.15 v)² / (2 a), computed (worked 5.05 m);
    - lean at the end at most 30 degrees.
  - Continuous on also: no tyre more than 0.05 m inside. Continuous off: the deepest sink recorded.
  - The outcome and each figure printed. meets_a_step takes the expectation as an argument; wheel_obstacle_test keeps the box car's "neither climbed nor stopped" until T6, and that predicate is nowhere in the 4x4's test.
- Backlog: B-ZSNZBLLVKFOF54B7 restated with the 4x4's result.
- The comparison (P6) for W11.1-W11.3.

**Files.** P8's T5a row and the backlog item.

**Disproofs, written before measuring.** W11.1 control: the chassis past the far face by 0.1 m or less, or a tyre past it (P9, then Q-O3). W11.2: a share outside [0.8, 1.05] at shipped. W11.3: outcome "none", or any of the five bounds failing on either run, or a precondition failing.

**Assertion-to-mutation checklist.** None of these trips the length precondition.

| assertion | defect | expected failure |
|---|---|---|
| W11.1 finite | append a NaN sample | fails |
| W11.1 the car reaches the wall | the wall moved to z = 220 m | at 25 m/s at most, 4 s carry the chassis' front at most about 103 m |
| W11.1 on: chassis past the near face ≤ 0.05 | the near face read 0.11 m nearer (WALL_AT - WALL_HALF - 0.11) | given "reaches the wall" (reach over near - 0.05), the reading is over 0.06 |
| W11.1 on: chassis and tyres past the far face ≤ 0 | the far face read as WALL_AT - 100 | the car starts at z = 0, so both reaches are past it by tens of metres |
| W11.1 on: no body beyond (as a physics claim) | run it with continuous off | fails, given the control's own assertion holds |
| W11.1 control: chassis > 0.1 m | run the control with continuous on | fails, given the on-run's own assertion holds |
| W11.1 control: tyres not past | tyre reach read from the chassis' reach | fails, given the chassis assertion holds |
| W11.2 finite | append a NaN sample | fails |
| W11.2 crossed: both rear wheels at least CLEAR_BY past the far edge (obstacle_fixture:132-140) | the distance reference: the far edge read 100 m further | both fail |
| W11.2 crossed, by the trace | the run's length cut to 0.5 s: coasting from 25 m/s, the rears reach at most about 11 m, short of the strip at 20 m | both fail (a strip moved sideways would not: these assertions read only z) |
| W11.2 lean at the end ≤ 10 | lean off the chassis' forward | at least 80 |
| W11.2 share [0.8, 1.05] | approach speed × 2 in the denominator (f > 1.05/0.8) | the share falls under 0.53 |
| W11.3 finite | append a NaN sample | fails |
| W11.3 reached (`met.reached`, the chassis' furthest front past the face over -0.05) | the distance reference: the face read as WALL_AT + 100 | furthest is under -79; touched is unaffected |
| W11.3 touched (a wheel's ground names the step's shape) | ask `any_wheel_on` of a second slab added 50 m to the side, in place of the step's shape | no wheel bears on it; reached is unaffected |
| on top needs the near face (table test) | drop `hub.z > WALL_AT` from the on-top predicate | the near-face row classifies hung |
| arrest's low end -0.5 exclusive (table test) | `f >= -0.5` in arrested | the boundary row classifies arrested |
| arrest's high end 0.1 (table test) | drop `f < 0.1` | the none row classifies arrested |
| rebound needs none on top (table test) | drop "none on top" from rebounded | the "none, partly on" row classifies rebounded (the hung row cannot show it: hung is tested first) |
| outcome not none | the step's top read 100 m higher and its face 100 m nearer (WALL_AT - 100) in the classifier | no wheel is on top and f is at least 80: none, on any run |
| at rest | read the fastest over the first STOP_WINDOW instead of the last | the car starts at 8 m/s |
| facing | heading read off the chassis' right axis | a car heading within 15 degrees reads 75 to 105 |
| thrown back | read +velocity.z instead of -velocity.z | at least the 8 m/s start |
| rolled back | measured as the furthest forward z less the start z (the distance driven) | given reached, the chassis travelled about 17 m, over 5.05 |
| lean ≤ 30 | lean off the chassis' forward | at least 60 |
| sink ≤ 0.05 | depth with 1.5 R | given touched, a wheel within contact reach of the step reads at least 0.5 R less Box3D's speculative distance, over 0.15 m |

**Depends on:** T1.

## Brief: w-stability-shape-tilt-4x4 (T5b)

**Purpose.** Rows W9 (the matrix and the worker threads), W10.1, W10.2 and W12 on the 4x4.

**DESIGN §4's rows:**
- "W9 stability | W's whole matrix, the shipped rate one of its cells; the worker-thread fixture"
- "W10.1 shape | W's: the sphere coasting at 15 m/s loses under 3 %, vertical RMS under 0.5 m/s2 (60/4) | measured only: the 32- and 16-sided hulls; standstill steering"
- "W10.2 rolling, production | W's: the sphere decelerates within 30 % of 0.015 g = 0.147 m/s2 (60/4, production)"
- "W12 tilt | W's (60/4)": W's band is [0.8 θ - 0.5°, 1.0 θ + 0.5°] about the theory's tipping angle θ, per side since T1.

**Observable criteria.** In the new src/assets/classic_w_stability_shape_tilt_test.pmr, split per step length as wheel_stability_test is if one function outgrows it. W10.2 runs `classic_fixture::the_4x4`; the rest `w_4x4`.
- W9: `cells_at` for each STEP_HZS × SUB_STEPS, so 240/8 is one cell, plus `fine_step_cell` and `repeats_to_the_bit`. Every 4x4 cell judged, 15/1 included. The fixture takes the expected-failure set as an argument: wheel_stability_test passes the box car's {15/1} until T6, the 4x4 none.
- Workers: `agree_between_workers` on the 4x4, and each car's `placed` height (T1's Outcome field, read before the first step) within 1e-5 m of car::placement_offset: far above f32 rounding near 1 m (1.2e-7) and far below the 7 mm defect.
- W10.1: `coasts` at 60/4: loss under 3 %, vertical RMS under 0.5 m/s². The prisms and `steers_standing_still` recorded.
- W10.2: `resists_by_the_spec` takes its coefficient from the vehicle (vehicle.spec.tyre.rolling_resistance), not its own RESISTANCE; the expected deceleration is r g. A precondition asserts r over 0. wheel_shape_test sets the box car's to 0.015 before the call. The 4x4 judged at 60/4 within 30 %. `coast_fixture::slows_by_the_rolling_resistance` (coast_fixture:26-39) likewise: its resisting run uses the supplied vehicle's own coefficient instead of overwriting it with RESISTANCE, a precondition asserts that coefficient over 0, the zero-resistance control run stays, and the judge is near(resisted - unresisted, r, 0.3) with r the vehicle's. It runs on `classic_fixture::the_4x4` (production), not `w_4x4`, whose r is 0; the box car's caller sets 0.015 before the call, so its figure is unchanged.
- W12: T1's signed `tips_where_the_mass_says` on the 4x4: each side in its band about its own θ (worked: 49.78 degrees toward +x, 48.02 toward -x), and each threshold run leaning toward its side.
- Backlog: B-MQZM3AZ76IWF3Y2H restated with the 4x4's 15/1 figure.
- The comparison (P6) for W9, W10.1, W10.2, W12.

**Files.** P8's T5b row and the backlog item.

**Disproofs, written before measuring.** W9: any judged bound failing in any cell (P9, then Q-O2); two runs or worker counts differing in any bit; a placement off by more than 1e-5 m. W10.1: a loss of 3 % or more, or an RMS of 0.5 m/s² or more. W10.2: a deceleration outside [0.7, 1.3] × r g, or the precondition failing. W12: a side's angle outside its band, or a threshold run leaning the wrong way.

**Assertion-to-mutation checklist.**

| assertion | defect | expected failure |
|---|---|---|
| W9 per cell (stability_fixture:146-168), each judged label in every judged cell | finite: append a NaN sample. Fastest speed ≤ 60: + 60.01. Fastest rotation ≤ 30: + 30.01. Travel past the lower stop and past the upper, each in [-100, 0.1]: + 100.11 (a shift over the band's width). Pitch and roll at the end ≤ 30: each read as the forward's (right axis') angle from the world's up, at least 60. Ride height within ride_bound: + bound + 1e-3, in the cells whose bound is over 0. Throttle share [0.9, 1.1]: theory's a × 1.3 (f > 1.1/0.9) | each fails in every cell that judges it |
| W9 rest speed at 1 ms ≤ 0.005 | + 0.0051 | fails |
| W9 +0 and -0 differ | same_bits replaced by == | `not same_bits(0, -0)` is false |
| W9 twice to the bit | the second drive's returned final transforms: one component + 1e-3 m after the run (comparison-only) | same_drive differs on that component |
| W9 1 worker and 4 agree | the four-worker drive's returned final transforms: one component + 1e-3 m after the run (comparison-only, as below) | same_drive differs on that component |
| workers: placement within 1e-5 m | build at y = 0 instead of placement_offset | off by 7 mm |
| workers: same crowd | after `drive_crowd` returns and the placement is recorded, the four-worker Outcome's last transform has its position's x + 1e-3 m (a comparison-only defect: the runs, the placement and its assertion are untouched; building a lane higher instead would fail the 1e-5 m placement check first and need not leave the settled transforms different) | same_crowd compares every body's final transform bit for bit (workers_fixture:53-56, :93-99) and that one differs |
| workers: touching contacts ≥ 800, each run | the count read / 1000 | no crowd of about 400 bodies, each in at most CONTACTS_OF_A_BODY 32 contacts, reaches 800 000: at most 13 |
| workers: more tasks with four, at every splittable step | compare the four-worker run's tasks with its own | split is 0 while splittable is over 0 (the passing run's own precondition) |
| W10.1 finite | append a NaN sample | fails |
| W10.1 loss ≤ 3 % | the start speed × 1.1 in the loss's denominator only | a passing loss (end over start within 1 ± 0.03) becomes at least 1 - 1.03/1.1 = 6.4 % |
| W10.1 start speed share [0.97, 1.03] | the reference 15 m/s × 1.1 in the share only (f > 1.03/0.97) | a passing share becomes at most 0.936 |
| W10.1 RMS ≤ 0.5 | g added to the vertical acceleration before the RMS | the RMS of (a + g) is at least its mean's size, at least g less a passing RMS: at least 9.3 m/s² |
| W10.2 within 30 % | expected deceleration 2 r g (f > 1.3/0.7) | a passing share falls to at most 0.65 |
| W10.2 precondition r > 0 | pass `w_4x4` | r = 0 fails it |
| W10 coast differential near r, 0.3 | the reference 2 r (f > 1.3/0.7 = 1.86) | a passing differential of at most 1.3 r is under 1.4 r |
| W10 coast precondition r > 0 | pass `w_4x4` | r = 0 fails it |
| W12 each side's band [0.8 θ - 0.5, θ + 0.5] | that side's θ × 1.3 in the band only | the band's low end 1.04 θ - 0.5 is over θ + 0.5 for any θ over 25 degrees (θ is 49.78 and 48.02): a passing angle falls under it |
| W12 lean side | ignore the sign in bank_at | the negative bank's run leans toward +x |
| W12 stable at 30: lean ≤ 60 | the stillness run banked at LAST_DEGREES (85) instead of 30 | over both sides' θ: the car tips, lean over 60 |
| W12 stable at 30: drift ≤ 0.05 | the stillness run's ground friction GRIP × 0.001 (0.01, against tan 30° = 0.58) | the car slides down the bank, metres in its run |
| W12 finite | append a NaN sample to the stillness run | fails |
| W12 tips by 85 | LAST_DEGREES read as 35 | under both θ: no threshold run tips, found is false |

**Depends on:** T1.

## Brief: box-car-removal (T6)

**Purpose.** DESIGN:127: "src/sim/box_car_fixture.pmr and src/sim/goose_car_fixture.pmr are deleted; a search of src for box_car or goose_car finds nothing. Each figure is recorded against the box car's and, where main's records state it, the Goose line's 4x4." goose_car_fixture and goose_parity_test went in T1. First, an audit.

**Observable criteria.**
- The audit, recorded in Evidence, first:
  - every row of DESIGN §4 has a 4x4 test at each rate its columns name;
  - every public W fixture function a wheel_*_test called has a 4x4 caller, or a written reason it goes;
  - every test function in every file T6 deletes (the 14 wheel_*_test.pmr and box_car_fixture_test.pmr: 59 at 77a7a8ce, listed by `mise x -- pomar test src --list` and by `rg -n 'fn test_' <file>`), one line each in Evidence: covered by a named 4x4 test, rehomed (below), or goes with a written reason (box car only, or the parser). A test that reads no car, or reads only scenario_fixture's own functions, is never in the third group;
  - the slice STATE.md's `### W-on-4x4 comparison` holds every row (4x4, box car, Goose 4x4 or "main states none"), W6.0 marked car-independent, W2.5 under T2a's heading and W6 run 2 under T3's.
  - A gap stops the task and goes back to the lead. T6 writes no comparison.
- Kept, rehomed before the deletion: the four car-independent tests the deleted files hold, with the helpers they use, their bounds and comments unchanged but for wording that names the box car:
  - new src/sim/joint_axes_test.pmr: wheel_axes_test.pmr:141 `test_identity_frames_slide_along_x_and_spin_about_z`, :152 `test_the_cars_frames_slide_along_up_and_spin_about_x`, :162 `test_a_positive_steering_target_turns_the_wheel_towards_plus_x`, with the raw-joint probe they use (wheel_axes_test.pmr:13-135: the constants, `Probe`, `Probe.build`, `step`, `probe_steps`, `component`, `unit`, `slide_along`, `spin_kept_about`, `Reach`, `reach_of`, `say`, `HELD_WITHIN`, `SPIN_KEPT_MORE`, `SPIN_LOST_LESS`, `SLIDES_AT_LEAST`), importing only std/vecmath, physics/box3d and sim/scenario_fixture;
  - new src/sim/scenario_fixture_test.pmr: wheel_stability_test.pmr:51 `test_a_car_turned_over_reads_as_far_from_upright_in_pitch_and_roll`. A `_test.pmr` beside its module is that module's test (pomar's AGENTS.md: "x_test.pmr beside x.pmr"), so it calls `roll_about` and `pitch_of` unqualified, as car_test.pmr calls car's functions, with no import of sim/scenario_fixture (a self-import) and, like car_test.pmr, no imports at all: it shares the module's, std/vecmath among them. It prints no figures: its evidence is the runner's `ok` line.
  - Each keeps its test_name, so its display name is unchanged; P5's capture before and after shows each passing with the same recorded figures.
- Deleted: src/sim/box_car_fixture.pmr, box_car_fixture_test.pmr, the 14 wheel_*_test.pmr files other than wheel_overlap_test.
- Rehomed, as tests on a `CarSpec` built in code, beside car_spec or car: the suspension figures per axle (399.5 / 390.8 kg, sag 0.0621 m, reduced mass 25.17 / 25.16 kg, joint hertz 7.97 / 7.88, damping 2.79 / 2.76), the Ackermann angles (33.0 / 25.2 degrees), geometry_fault's refusal of a centre outside the axles, and Car.build's refusal of a tub of no extent.
- Parser-only, removed with the parser: cites, unknown key, lock_at's words, and the zero-inertia refusal (Chassis.read's MIN_INERTIA). No production seam refuses zero inertia; T6 does not claim geometry_fault does.
- Removed: `car::Vehicle.centred`, `suspension::Mount.centred`, `Corner.derive`, `axle_share`, `car_spec::CarSpec.parse` and its readers; the old-expectation arguments wherever only the box car passed them.
- src/assets/session_test.pmr:213's literal renamed. The prose that names the box car, fixed to name the 4x4 or nothing: src/sim/car.pmr:43, src/content/car_spec.pmr:3, src/content/vehicle_tuning_test.pmr:7, src/sim/overlap_fixture.pmr:3, src/sim/rest_fixture.pmr:136, src/sim/workers_fixture.pmr:5, physics/wheel_contact_test.pmr:40 and :955. Line numbers are at 77a7a8ce: re-find each by `rg -n -i 'box car|box_car' src physics` before editing.
- B-OL2FC6ITFH6L7KHE and B-XB6XZPM3RJ3DGBER checked to still read true; no backlog edit.
- `rg -i 'box_car|goose_car' src` is empty. `mise run check`, `mise run test` and `mise run box3d-test` are green; run `mise run test-check-imports` if the toolchain lists change.

**Files.** P8's T6 row, src/sim/car.pmr, src/sim/suspension.pmr, the fixtures' old-expectation arguments, the new rehomed test files (the CarSpec suspension and geometry tests, src/sim/joint_axes_test.pmr and src/sim/scenario_fixture_test.pmr), the files named above. The four moved tests make no new measured claim and change no bound, so they need no mutation; the audit line records each one's pass before and after the move. The 4x4's callers in src/assets/classic_w_*_test.pmr may change only where a removed old-expectation argument changes a fixture's signature: the call drops that argument, nothing else. No 4x4 test's bounds or figures.

**Assertion-to-mutation checklist.** The rehomed tests carry over the claims they had, on a spec built in code:

| assertion | defect | expected failure |
|---|---|---|
| sprung mass per axle (± 0.1 kg) | the chassis mass × 1.01 | front 399.51 becomes 403.5 kg |
| sag (± 1e-4) and joint hertz (± 0.01) | the spec's body_hertz × 1.6 | sag 0.0621 becomes 0.0243 m; joint hertz 7.97 becomes 12.75 |
| reduced mass (± 0.01) | the chassis' inertia.x × 0.5 | 25.17 / 25.16 become 24.83 / 24.80 kg |
| joint damping (± 0.01) | the spec's damping_ratio × 1.1 | 2.79 / 2.76 become 3.07 / 3.03 |
| Ackermann angles | lock_at Centreline where the test builds InnerWheel, or the reverse | the angles fail |
| centre between the axles | centre z beyond the front axle | geometry_fault refuses it; with the check removed, the test fails |
| tub of no extent | a zero-size box | Car.build refuses it; with the check removed, the test fails |

**Depends on:** T1, T2a, T2b, T3, T4, T5a, T5b, all merged.
