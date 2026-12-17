---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - Every W fixture derives the 4x4's corners from its own mounts (rg 'Corner.derive' src/sim -g '*_fixture.pmr' empty) and every row task gets the 4x4 one way, per W-ON-4X4.md's T1 brief
  - classic_theory_test meets T1's observable criteria within their propagated tolerances (W-ON-4X4.md, T1 'Observable criteria')
  - Goose parity's output captured whole with -v and recorded as the historical baseline before goose_parity_test and goose_car_fixture are deleted
  - Every box car figure equals the P5 baseline; check, test and box3d-test pass; each measured claim has its disproof and a failing mutation in Evidence
---

# task/w-harness-4x4

## Purpose
Make W's fixtures and theory right for a car with per-corner mounts, a placement offset and an off-centre mass, give every W row task one way to get the 4x4, and retire the Goose parity test so the parallel row tasks never meet it. No W row is judged on the 4x4 here (W-ON-4X4.md, Brief T1).

## Scope
In: the fixtures' corners from the vehicle's mounts, the theory from the vehicle, the signed tilt table, the workers' placement, the shared bit comparison, classic_fixture's `the_4x4` and `w_4x4`, the comparison skeleton, classic_theory_test, the Goose parity capture and deletion.
Out: any W bound or window, the box car's own expectations (T6), the rows' 4x4 runs (T2a to T5b).

## Context & constraints
The box car's figures must read the same as the baseline captured before the change (`/scratch/agent1/darg/U-W72PVN36ZDH43HSD/baseline.txt`, `mise run test -- -v`, 1009 passed). The box car's vehicle is `Vehicle.centred`, so every corner, offset and lateral centre of its theory is the spec's own.


## Next
coder works T1 from ../../slice/U-CZPIW4VEQATBJEAG-drivable-4x4/W-ON-4X4.md (Common preamble + Brief T1)

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Disproofs, written before any 4x4 figure was measured

Each claim is disproved by its figure falling outside its tolerance, the tolerance being the propagation in W-ON-4X4.md (Brief T1, "Observable criteria"), set over the outward-rounded bound. The tests' comments carry each derivation. Beyond them:
- the two sides' tipping angles are equal (they differ by 1.76 degrees: the centre is 23 mm off the hubs' middle);
- a threshold run leans away from its bank's side (a bank toward +x puts the +x side down, so its roll is negative);
- a box car figure differs from the baseline.

### Runs

- `mise run check`: passes. `mise run box3d-test`: 118 passed, 0 failed. `mise run fmt` run last.
- `mise run test -- -v` (DARG_REQUIRE_VEHICLE_SOURCES=1): 997 passed, 0 failed. Baseline before the change: 1009. The difference is -22 (goose_parity) +9 (classic_theory_test) +1 (car_test, InnerWheel) -0.
- `rg 'Corner.derive' src/sim -g '*_fixture.pmr'`: empty.
- Diff of the two `-v` captures with the 22 goose tests taken out of the baseline (`/scratch/agent1/darg/U-W72PVN36ZDH43HSD/diff2.txt`): only these differ.
  - New: the 9 theory tests, the InnerWheel test, W12's toward -x lines and the roll record and "goes over toward the side it is banked to" check.
  - Renamed: W12's static tipping angle label (it now names the distance from the whole car's centre to the side's hubs). The box car's value is the same, 49.21115.
  - 4x4, not box car: `test_the_4x4s_estimates_move_the_side_load_by_m_a_h_over_t_in_a_steady_corner`: M a h / t 2782.8125 to 2811.275 N at steer 0.2 (4056.7 at 0.3), because the theory's h now has the 7 mm placement offset (0.6478 m, not 0.6412 m). Its bounds were not touched and it still passes.
  - Box car: W3.2 "the rear brake's margin under what its tyre holds" 0.0423913 to 0.04239154. See the learning in Harvest: the same quantity summed per corner instead of per axle, a rounding of two ulps of the ratio before the 1 is taken off (ulp 1.2e-7 at 1.04). It is a theory figure only; no bound moved.

### The 4x4's theory against the oracle (classic_theory_test -v)

| figure | theory | oracle |
|---|---|---|
| whole car's centre height | 0.6477941 m | 0.6477941 m |
| whole car's centre along x | -0.022997683 m | -0.022997683 m |
| tipping bank toward +x, toward -x | 49.77924, 48.02193 degrees | 49.77924, 48.02193 |
| front, rear axle stiffness | 126128.1, 123470.27 N/m | same |
| front share of the roll stiffness | 0.5053242 | 0.5053242 |
| squat at 3 m/s^2 | 0.008144668 rad | 0.008144669 |
| rear margin RL, RR at pedal 1.0 | 0.007088065, 0.07030332 | 0.007087946, 0.07030332 |
| rear margin RL, RR at pedal 0.8 | 0.35728776, 0.4431075 | 0.35728776, 0.44310737 |
| grip torque RL, RR at pedal 0.8 | 893.9099, 950.4308 N m | 893.9099, 950.4307 |
| lock hold RL, RR at the full pedal | 21.41272, -25.877075 N m | same |

The theory and the oracle agree far inside every propagated bound. They are not fed the same shares: the theory reads the rig's, which the rig derives independently through `suspension::load_shares` from the hubs and the centre, and the oracle reads golden's by fitting id. Their agreement is the rig's agreement with golden. The bounds carry what that agreement allows, so they stay as derived. RR's lock hold is negative: a locked RR gives way at the full pedal, which the box car's one figure for both rear wheels cannot show.

### Mutations (each applied alone, the named assertion failed, then reverted; git status clean of them)

| defect | what failed | miss against its bound |
|---|---|---|
| h without the placement offset | height test (and the tipping, squat, margin, grip tests) | 6.56 mm against 1 mm |
| c_x taken as the hubs' mean x | centre-along-x test and the tipping test | 23.0 mm against 1 mm; 0.0151 rad against 1.4e-3 |
| axle stiffness as 2 x the left spring | axle stiffness, squat, margin, grip torque and lock hold | 4122.9 N/m against 13.9 (3.3 %); squat 3.4 % against 0.16 % |
| roll share as 2 x the left spring | roll-share test | 1.8e-4 against 2e-5 |
| transfer split evenly in the rear margin | margin test, grip torque | 0.0136 against 1e-3; 8.96 N m against 1 |
| grip torque without the transfer | grip torque test | 259.3 N m against 1 |
| locked corner without its transfer | lock hold test | RL -303.2 against 21.4 N m |
| RR solved with RL's deceleration | lock hold test | 4.72 N m against 1 |
| tipping bank without c_x | tipping test | 0.0151 rad against 1.4e-3 |
| roll made unsigned in tilt_fixture | `W12 the car goes over toward the side it is banked to` on the +x side | FAIL |
| bank's sign ignored in bank_at | the same check on the -x side | FAIL |
| InnerWheel treated as Centreline in full_lock_tangent | `test_a_lock_at_the_inner_wheel_turns_the_inner_wheel_by_the_lock` | 0.722 rad against the lock 0.611 |

The assertions of a test run in order, so a mutation proves only the first assertion it reaches. The table above is therefore completed by targeted mutations, one per assertion or loop cell, each with its log under `/scratch/agent1/darg/U-W72PVN36ZDH43HSD/mut/` (review round 1). Each was applied alone and reverted, and `git status` was clean after each.

| log | defect | the failure line |
|---|---|---|
| A_tipping_minus_x.log | the -x side's bank without c_x, the +x side right | `classic_theory_test.pmr:152: toward -x: 0.8537459 rad, the oracle's 0.8381408` (0.0156 rad against 1.4e-3) |
| B_tipping_separation.log | both banks `atan(half track / h)`, the two oracle assertions taken out of the test for this run | `classic_theory_test.pmr:151: the sides tip at the same angle, 0.8537459 and 0.8537459 rad`. The separation assertion cannot fail alone with the oracle's two held: each is within 0.0014 of values 0.0307 apart, so the two together keep the sides over 0.0279 apart. It is a stated redundancy, shown by this run |
| C1_axle_front.log | the front axle's left spring doubled | `:169: the stiffness is 187130.72 N/m, the oracle's 126128.1 N/m` (front iteration) |
| C2_axle_rear.log | the rear axle's left spring doubled | `:169: the stiffness is 183143.97 N/m, the oracle's 123470.266 N/m` (rear iteration; the front line passed before it) |
| D1 to D4 `_margin_*.log` | the transfer split evenly (0.5) in one cell | D1 pedal 1.0 RL: `:221: margin -0.006512761, the oracle's 0.007087946`. D2 pedal 1.0 RR: `0.08390427` against `0.07030332`. D3 pedal 0.8 RL: `0.34368694` against `0.35728776`. D4 pedal 0.8 RR: `0.4567082` against `0.44310737`. Each miss is over 0.0136 against 1e-3 |
| E1_grip_RL.log, E2_grip_RR.log | one wheel's load without the transfer | E1 `:238: wheel 2: 1153.2081 N m, the oracle's 893.9099`; E2 `wheel 3: 1227.644 N m, the oracle's 950.4307` (the line for wheel 2 passed before it) |
| F1_lock_RL.log, F2_lock_RR.log | one locked wheel without its transfer | F1 `:265: wheel 2: -303.20813 N m, the oracle's 21.41272`; F2 `wheel 3: -377.64404 N m, the oracle's -25.877075` |
| G_centreline.log | Centreline read as the inner-wheel formula | `car_test.pmr:38: a lock at the centreline turns the inner wheel past it` |

The Centreline allowance of 0.01 rad is derived from the geometry, not fitted to the result: with t = tan 35 degrees = 0.7002, wheelbase 2.54 m and half track 0.743 m the inner wheel turns atan(L t / (L - h t)) = 0.7220 rad against the lock's 0.6109, which is 0.1111 rad more (the test's comment carries it). The allowance sits over the f32 arithmetic's 1e-6 and under a ninth of the geometric excess, so it reads the two readings apart.

### Box car exception to P5: W3.2 (approved by the lead, review round 1)

P5 asks every box car figure to equal the baseline. The lead approves one exception: W3.2 "the rear brake's margin under what its tyre holds" may differ by at most 2^-22 = 2.384e-7 absolute. No other baseline figure may differ, and none does (the diff in the Runs section).
- Before: the margin of the whole rear axle, `((0.5 g)(M (1 - front share) - M h a / (L g)) R mu / (pedal torque - I a / R)) - 1`, which is half of `[M (1 - front_share) - M h a / (L g)] g` held at mu and R over the road's torque.
- After: the same for one wheel, `((M_c rear_axle_share / 2 + m_w) g - f M h a / L) mu R / (pedal torque - I a / R) - 1` with f = 1/2 for the centred car's equal springs. They are algebraically equal; only the order of the f32 operations differs. Astra traced both paths.
- The bound: the ratio holds / road torque is about 1.0424, where an f32 step is 2^-23 = 1.19e-7, and the margin takes 1 off it exactly. A different order of the operations may move the ratio by two steps, 2^-22 = 2.384e-7. Observed 0.0423913 to 0.04239154, a difference of 2.4e-7 at the printed digits, which is within it.

### P3 and P7 (review round 1)

New tests' wall times, as information. Each `classic_theory_test` figure is an approximation: the time to the end of the oracle's read, where a run with an `assert(false)` after it stops the test (the rest of a test is a few float operations); logs `H_peak_debug.log` (debug) and `I_peak_release.log` (release). The car_test figure is to the end of the test.
- `test_the_4x4s_whole_centre_stands_at_the_height_golden_and_the_placement_give`: 0.82 s debug, 0.43 s release.
- `test_the_4x4s_whole_centre_lies_where_golden_puts_the_chassis_and_the_wheels_balance_it`: 0.80 s debug, 0.42 s release.
- `test_the_4x4_tips_toward_each_side_at_the_angle_its_own_distance_to_the_centre_gives`: 0.80 s debug, 0.42 s release.
- `test_the_4x4s_axles_are_as_stiff_as_golden_s_shares_of_the_chassis_weight`: 0.81 s debug, 0.42 s release.
- `test_the_4x4s_front_axle_gives_its_springs_share_of_the_roll_stiffness`: 0.80 s debug, 0.42 s release.
- `test_the_4x4_squats_as_much_as_its_springs_and_golden_s_centre_say`: 0.81 s debug, 0.42 s release.
- `test_each_rear_wheels_margin_under_its_grip_is_the_oracles_at_both_pedals`: 0.81 s debug, 0.42 s release.
- `test_each_rear_tyres_grip_torque_at_four_fifths_of_the_pedal_is_the_oracles`: 0.80 s debug, 0.42 s release.
- `test_each_rear_wheel_locked_alone_holds_by_the_oracles_figure_at_the_full_pedal`: 0.80 s debug, 0.42 s release.
- `test_a_lock_at_the_inner_wheel_turns_the_inner_wheel_by_the_lock`: 0.00 s debug and release, stopped by an `assert(false)` after its last assertion (car_test.pmr:39; `J2_cartest_debug_end.log`, `J2_cartest_release_end.log`). The earlier `J_cartest_release.log` stopped at line 33, before the steering calculations, and is superseded.

Arena peaks: every one of the nine tests makes one 256 MB arena (268435456 bytes) and the oracle's read, which builds the 4x4's vehicle from the fetched sources, peaks at 107436584 bytes (40 %) in debug and in release alike. No arena fails, so none is resized. `car_test` makes no arena.

### P8 exceptions (approved by the lead, review round 1)

- The caller migration in `pilot_test`, `game_test` and `overlay_reading_test` from `game_fixture::the_4x4` to `classic_fixture::the_4x4`, which removing the private copy needs.
- The removed ref to `src/sim/goose_parity_test.pmr` in learning L-3RRV7OLTU6OIWGXX, which the hook refused to leave dangling.

### The Goose box car's parity at Box3D f555ee4 (historical baseline)

Capture of `mise run test -- --run goose_parity -v` before goose_parity_test and goose_car_fixture were deleted: `/scratch/agent1/darg/w-harness-4x4/goose_parity.txt` (692 lines, 22 passed, 0 failed). The figures, without the run and ok lines:

```
W1 rest: drift of the chassis' height = -0.0011456609   [-0.005, 0.005] recorded
W1 rest: the axle furthest from square = 5.722046e-06   [0.0, 0.005] recorded
W1 rest: the tyre furthest from the ground, hub height less radius = 0.001188308   [0.0, 0.005] recorded
W1 rest: the hub furthest off its suspension line = 7.176083e-07   [0.0, 0.001] recorded
W1 rest: travel of a wheel against its sag = 0.062110066   [0.04969804, 0.07454706] recorded
W1 rest, provisional: a wheel's suspension load over its corner's sprung weight and its own, less one = -0.00018882751
W1 rest, derived: what the arithmetic of the travel's reading alone allows of that, as a share = 2.7118822e-06
W1 rest: a wheel's load is valid, its suspension off the stops recorded
W1 rest: travel of a wheel against its sag = 0.062108666   [0.04969804, 0.07454706] recorded
W1 rest, provisional: a wheel's suspension load over its corner's sprung weight and its own, less one = -0.00020992756
W1 rest, derived: what the arithmetic of the travel's reading alone allows of that, as a share = 2.7118826e-06
W1 rest: a wheel's load is valid, its suspension off the stops recorded
W1 rest: travel of a wheel against its sag = 0.06210947   [0.04969804, 0.07454706] recorded
W1 rest, provisional: a wheel's suspension load over its corner's sprung weight and its own, less one = -0.00019836426
W1 rest, derived: what the arithmetic of the travel's reading alone allows of that, as a share = 2.7206206e-06
W1 rest: a wheel's load is valid, its suspension off the stops recorded
W1 rest: travel of a wheel against its sag = 0.06210819   [0.04969804, 0.07454706] recorded
W1 rest, provisional: a wheel's suspension load over its corner's sprung weight and its own, less one = -0.00021785498
W1 rest, derived: what the arithmetic of the travel's reading alone allows of that, as a share = 2.720622e-06
W1 rest: a wheel's load is valid, its suspension off the stops recorded
W1 rest: the loads sum to the car's weight = 17507.281   [17160.635, 17861.068] recorded
W1 rest: the resultant is available recorded
W1 rest: the resultant's load is the car's weight = 17510.852   [17510.676, 17511.027] recorded
W1 rest: worst window's disagreement of the resultant with the momentum, as a share of the weight's impulse = 6.9711234e-08   [0.0, 1e-05] recorded
W1 rest: the front axle's share of the load = 0.48667386   [0.47667167, 0.49667165] recorded
W1 rest: the chassis touches no wheel recorded
W1 rest, sleep off: the tyre furthest from the ground, hub height less radius = 0.0011962354
W1 load: the resultant's worst window's disagreement with the momentum, as a share of the weight's impulse = 6.9711234e-08   [0.0, 1e-05] recorded
W1 load: the wheels' loads, summed, over the resultant's load, worst step, as a share of the weight = 0.29851767
W1 load: the wheels' loads, summed, over the resultant's load, mean over the steps, as a share of the weight = 0.29827103
W1 load: every wheel's load is valid, its suspension off the stops recorded
W1 load: the front axle's share of the load on the rolling car = 0.48365963   [0.47667167, 0.49667165] recorded
W1 ring-down: time of the undershoot = 0.36666667
W1 ring-down: undershoot share of the drop = 0.039027814
W1 ring-down: the frequency = 1.9599946   [1.6, 2.4] recorded
W1 ring-down: the damping ratio = 0.7182988   [0.54999995, 0.85] recorded
W1 ring-down: the chassis' furthest from rest after it should have settled = 0.0   [0.0, 0.005] recorded
W1 sleep: a resting car sleeps within three seconds recorded
W1 sleep: speed on falling asleep = 0.0
W1 sleep: the car stays asleep when a motor is set on the joint = true
W1 sleep: speed after the control = 0.0
W1 sleep: speed reached by a throttle on a sleeping car = 1.4207153   [0.5, 1000.0] recorded
W1 sleep: the throttle woke it recorded
W1 slope: how far the handbrake lets the car slip in five seconds = 0.0066963322   [0.0, 0.05] recorded
W1 slope: the resultant is available recorded
W1 slope: the resultant's load less the weight's part along the road's normal, over the weight, mean over the last second = 1.1153798e-07   [-1e-05, 1e-05] recorded
W1 slope: the resultant's friction less the weight's part along the road, over the weight, mean over the last second = -2.7884495e-08   [-1e-05, 1e-05] recorded
W1 slope: the predicted acceleration = 2.4605944
W1 slope: how far the free car rolls in three seconds = 11.084822   [8.858141, 13.28721] recorded
W2 predicted acceleration = 2.8376665
W2 largest speed error against a t, as a share of a t = 0.029416444   [0.0, 0.08] recorded
W2 speed at the end = 26.290264
W2 the spin clamp's speed, which the car passes = 17.67146
W2 the car passes the spin clamp's speed recorded
W2 heading drift in degrees = 0.021964885   [0.0, 0.5] recorded
W2 lateral drift = 0.014768385   [0.0, 1.0] recorded
W2 steady pitch in degrees against the springs' squat = 0.6299382   [0.18044478, 0.6804448] recorded
W2 wheel spin ahead of the road at most, at 60 Hz = 0.18570912
W2 wheel spin behind the road at most, at 60 Hz = 0.0
W2 wheel spin ahead of the road at most, at 240 Hz = 0.018125892
W2 wheel spin behind the road at most, at 240 Hz = 0.0
W2 wheel readings of the run at 240 Hz: 8304 wheel readings, at least 6912 recorded
W2 worst wheel spin error against the road at 240 Hz = 0.018125892   [0.0, 0.03] recorded
W2 control: the clamp's speed without fast rotation = 17.67146
W2 control: the car's speed at the end without fast rotation = 16.939718
W2 control: that speed as a share of the clamp's = 0.95859194
W2 traction: the grip acceleration, mu g = 7.6518
W2 traction: the acceleration = 7.5965443
W2 traction: the acceleration as a share of grip's = 0.9927787   [0.9, 1.02] recorded
W2 traction: pitch in degrees = 2.9112005   [0.0, 6.0] recorded
W3.1 stopping distance as a share of v^2 / 2 mu g = 0.9965948   [0.9, 1.1] recorded
W3.1 wheel readings from the time the brake takes to lock until the car slows to 1 m/s: 368 wheel readings, at least 330 recorded
W3.1 the surface of the fastest wheel as a share of the road's speed, at most, from the time the brake takes to lock = 0.00022042525   [0.0, 0.05] recorded
W3.1 heading change in degrees = 0.004018258   [0.0, 2.0] recorded
W3.1 lateral displacement = 0.000107417596   [0.0, 0.15] recorded
W3.1 dive pitch in degrees = -1.1840924   [-1.741049, -0.5803497] recorded
W3.1 the run lasts two seconds past the stop recorded
W3.1 distance moved in the two seconds after the stop = 0.0064579803   [0.0, 0.02] recorded
W3.2 predicted deceleration = 5.0672617
W3.2 deceleration = 5.152382   [4.661881, 5.4726424] recorded
W3.2 every step of the window has valid, positive suspension estimates recorded
W3.2 directional: the front axle's share of the suspension estimates less the car's static share = 0.1243017
W3.2 directional: the front axle's share of the suspension estimates is over the car's static share recorded
W3.2 one sub-step: the whole car's deceleration along the road, from its momentum = 5.0792165
W3.2 one sub-step: the transfer from the rear axle to the front, as a share of the weight = 0.12915598
W3.2 one sub-step omitted: wheel spin = 0.002442249
W3.2 one sub-step omitted: the chassis' pitch rate = 9.5974516e-05
W3.2 one sub-step omitted: the bodies' motion about the car's centre = 5.7158748e-05
W3.2 one sub-step omitted: vertical momentum = 0.00026862934
W3.2 one sub-step omitted: the weight's lever h / L off nominal = 0.0016822026
W3.2 one sub-step omitted: the centre's place off nominal = 0.0016584396
W3.2 one sub-step: the front axle's share of the contact load less Mah/L = 0.002385676
W3.2 one sub-step omitted: rounding = 3.7380925e-08
W3.2 one sub-step: the front axle's share of the contact load against Mah/L, within the omitted terms together = 0.002385676   [-0.006204691, 0.006204691] recorded
W3.2 the rear brake's margin under what its tyre holds, as a share of the torque the road supplies = 0.1964271
W3.2 rear wheels' spin lag behind v / R at most, at 60 Hz, as a share = 0.14418983
W3.2 rear wheels' spin ahead of v / R at most, at 60 Hz, as a share = 0.0
W3.2 rear wheels' spin lag behind v / R at most, at 240 Hz, as a share = 0.023174703
W3.2 rear wheels' spin ahead of v / R at most, at 240 Hz, as a share = 0.0028992891
W3.2 front wheels' spin lag behind v / R at most, at 60 Hz, as a share = 0.11245626
W3.2 front wheels' spin ahead of v / R at most, at 60 Hz, as a share = 0.0043480396
W3.2 front wheel readings at 240 Hz over the whole window: 1056 wheel readings, at least 950 recorded
W3.2 front wheels' spin error against v / R at most, at 240 Hz, as a share = 0.010955989   [0.0, 0.03] recorded
W3.3 predicted deceleration = 3.28811
W3.3 deceleration = 3.2225664   [2.8935368, 3.6826832] recorded
W3.3 one sub-step: the whole car's deceleration along the road, from its momentum = 3.2468345
W3.3 one sub-step: the transfer from the rear axle to the front, as a share of the weight = 0.08256157
W3.3 one sub-step: the omitted terms together, as a share of the weight = 0.004966783
W3.3 one sub-step omitted: wheel spin, the locked rear's included = 0.0007827029
W3.3 one sub-step omitted: the weight's lever h / L off nominal = 0.0012535619
W3.3 one sub-step omitted: the centre's place off nominal = 0.0021854043
W3.3 one sub-step: the front axle's share of the contact load less Mah/L = 0.001957357
W3.3 one sub-step: rear wheel readings at 240 Hz over the whole window: 576 wheel readings, at least 518 recorded
W3.3 one sub-step: the rear wheels' surface as a share of the road's speed, at most = 0.00085889216   [0.0, 0.05] recorded
W3.3 one sub-step: the front axle's share of the contact load against Mah/L, within the omitted terms together = 0.001957357   [-0.004966783, 0.004966783] recorded
W3.3 rear wheel readings at 60 Hz over the whole window: 144 wheel readings, at least 129 recorded
W3.3 the rear wheels' surface as a share of the road's speed, at most = 0.000374412   [0.0, 0.05] recorded
W3.3 front wheels' spin ahead of v / R at most, at 60 Hz, as a share = 0.0362885
W3.3 front wheels' spin lag behind v / R at most, at 60 Hz, as a share = 0.0
W3.3 front wheels' spin ahead of v / R at most, at 240 Hz, as a share = 0.0039873123
W3.3 front wheels' spin lag behind v / R at most, at 240 Hz, as a share = 0.0
W3.3 front wheel readings at 240 Hz over the whole window: 576 wheel readings, at least 518 recorded
W3.3 front wheels' spin error against v / R at most, at 240 Hz, as a share = 0.0039873123   [0.0, 0.03] recorded
W3.3 largest heading change in degrees = 0.28055084   [0.0, 15.0] recorded
W3.4 effective friction on the patch = 0.312
W3.4 samples with all four wheels on the patch only, from the first to the first that is not = 26.0
W3.4 the patch window is at least six elapsed steps recorded
W3.4 deceleration on the patch, of the whole car = 3.0182073   [2.6934338, 3.4280066] recorded
W3.4 wheel readings on the patch once the brake has locked them: 80 wheel readings, at least 4 recorded
W3.4 the surface of the fastest wheel on the patch as a share of the road's speed, at most = 7.37086e-05   [0.0, 0.05] recorded
W3.4 the far slab holds all four wheels, alone, from the first arrival through the deadline and the half second after recorded
W3.4 the pedal's deceleration is back by the deadline recorded
W3.4 deceleration in the half second after the deadline, of the whole car = 5.0846095   [4.4591904, 5.675333] recorded
W3.4 steps in which a wheel bears on two shapes = 4.0
W3.4 control, Box3D's default mixing: deceleration on the patch = 4.7146864
W3.4 control: the geometric mean's prediction = 5.479568
W6.0 the overlap before the run = 0.100000024   [0.099, 0.101] recorded
W6.0 the overlap after a second, filtered = 0.100000024   [0.099, 0.101] recorded
W6.0 the overlap's furthest deviation from where it was put, over every step = 2.2351742e-08   [0.0, 0.001] recorded
W6.0 Box3D reports no contact between the sphere and the box recorded
W6.0 the sphere's fastest speed = 0.0   [0.0, 0.0001] recorded
W6.0 control: Box3D reports a contact between the sphere and the box recorded
W6.0 control: the overlap after a second, pushed out = 2.7775764e-05   [-0.005, 0.005] recorded
W6.0 control: the sphere's fastest speed = 0.076675676
W8 drop 0.1 m, 2 sub-steps: every state is finite recorded
W8 drop 0.1 m, 2 sub-steps: upward speed as a share of the impact speed = 0.078580104   [0.0, 1.05] recorded
W8 drop 0.1 m, 2 sub-steps: chassis height at the end = -0.0046647787   [-0.01, 0.01] recorded
W8 drop 0.1 m, 2 sub-steps: chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 0.1 m, 2 sub-steps: pitch at the end in degrees = 0.005713234   [0.0, 0.5] recorded
W8 drop 0.1 m, 2 sub-steps: roll at the end in degrees = 0.00046167453   [0.0, 0.5] recorded
W8 drop 0.1 m, 2 sub-steps: the hub furthest off its line at the end = 3.1770476e-06   [0.0, 0.005] recorded
W8 drop 0.1 m, 2 sub-steps: the deepest a tyre centre went below its rest height = 0.0076922476   [0.0, 0.05] recorded
W8 drop 0.1 m, 2 sub-steps: the tub's nearest to the ground = 0.29546422   [0.03, 100.0] recorded
W8 drop 0.1 m, 2 sub-steps: travel past the upper stop = 0.0   [0.0, 0.03] recorded
W8 drop 0.1 m, 2 sub-steps: the hub furthest off its line = 0.00016000599   [0.0, 0.03] recorded
W8 drop 0.1 m, 4 sub-steps: every state is finite recorded
W8 drop 0.1 m, 4 sub-steps: upward speed as a share of the impact speed = 0.07571652   [0.0, 1.05] recorded
W8 drop 0.1 m, 4 sub-steps: chassis height at the end = -0.001185596   [-0.01, 0.01] recorded
W8 drop 0.1 m, 4 sub-steps: chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 0.1 m, 4 sub-steps: pitch at the end in degrees = 0.0014376751   [0.0, 0.5] recorded
W8 drop 0.1 m, 4 sub-steps: roll at the end in degrees = 1.2809119e-05   [0.0, 0.5] recorded
W8 drop 0.1 m, 4 sub-steps: the hub furthest off its line at the end = 6.2124906e-07   [0.0, 0.005] recorded
W8 drop 0.1 m, 4 sub-steps: the deepest a tyre centre went below its rest height = 0.0022304356   [0.0, 0.05] recorded
W8 drop 0.1 m, 4 sub-steps: the tub's nearest to the ground = 0.29985717   [0.03, 100.0] recorded
W8 drop 0.1 m, 4 sub-steps: travel past the upper stop = 0.0   [0.0, 0.03] recorded
W8 drop 0.1 m, 4 sub-steps: the hub furthest off its line = 4.8121077e-05   [0.0, 0.03] recorded
W8 drop 0.1 m, 8 sub-steps (control): every state is finite recorded
W8 drop 0.1 m, 8 sub-steps (control): upward speed as a share of the impact speed = 0.08224635   [0.0, 1.05] recorded
W8 drop 0.1 m, 8 sub-steps (control): chassis height at the end = -0.0011971593   [-0.01, 0.01] recorded
W8 drop 0.1 m, 8 sub-steps (control): chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 0.1 m, 8 sub-steps (control): pitch at the end in degrees = 0.0014304295   [0.0, 0.5] recorded
W8 drop 0.1 m, 8 sub-steps (control): roll at the end in degrees = 1.11862e-05   [0.0, 0.5] recorded
W8 drop 0.1 m, 8 sub-steps (control): the hub furthest off its line at the end = 2.5002269e-06   [0.0, 0.005] recorded
W8 drop 0.1 m, 8 sub-steps (control): the deepest a tyre centre went below its rest height = 0.0022154152
W8 drop 0.1 m, 8 sub-steps (control): the tub's nearest to the ground = 0.2984835   [0.03, 100.0] recorded
W8 drop 0.1 m, 8 sub-steps (control): travel past the upper stop = 0.0   [0.0, 0.03] recorded
W8 drop 0.1 m, 8 sub-steps (control): the hub furthest off its line = 1.2998037e-05   [0.0, 0.03] recorded
W8 drop 0.5 m, 2 sub-steps: every state is finite recorded
W8 drop 0.5 m, 2 sub-steps: upward speed as a share of the impact speed = 0.15386423   [0.0, 1.05] recorded
W8 drop 0.5 m, 2 sub-steps: chassis height at the end = -0.0047218204   [-0.01, 0.01] recorded
W8 drop 0.5 m, 2 sub-steps: chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 0.5 m, 2 sub-steps: pitch at the end in degrees = 0.0057005435   [0.0, 0.5] recorded
W8 drop 0.5 m, 2 sub-steps: roll at the end in degrees = 0.00097203   [0.0, 0.5] recorded
W8 drop 0.5 m, 2 sub-steps: the hub furthest off its line at the end = 9.959194e-06   [0.0, 0.005] recorded
W8 drop 0.5 m, 2 sub-steps: the deepest a tyre centre went below its rest height = 0.015446216   [0.0, 0.05] recorded
W8 drop 0.5 m, 2 sub-steps: the tub's nearest to the ground = 0.22972637   [0.03, 100.0] recorded
W8 drop 0.5 m, 2 sub-steps: travel past the upper stop = 0.0   [0.0, 0.03] recorded
W8 drop 0.5 m, 2 sub-steps: the hub furthest off its line = 0.00030927747   [0.0, 0.03] recorded
W8 drop 0.5 m, 4 sub-steps: every state is finite recorded
W8 drop 0.5 m, 4 sub-steps: upward speed as a share of the impact speed = 0.13703895   [0.0, 1.05] recorded
W8 drop 0.5 m, 4 sub-steps: chassis height at the end = -0.0012464523   [-0.01, 0.01] recorded
W8 drop 0.5 m, 4 sub-steps: chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 0.5 m, 4 sub-steps: pitch at the end in degrees = 0.0014368661   [0.0, 0.5] recorded
W8 drop 0.5 m, 4 sub-steps: roll at the end in degrees = 1.9251826e-05   [0.0, 0.5] recorded
W8 drop 0.5 m, 4 sub-steps: the hub furthest off its line at the end = 1.5274926e-06   [0.0, 0.005] recorded
W8 drop 0.5 m, 4 sub-steps: the deepest a tyre centre went below its rest height = 0.004219651   [0.0, 0.05] recorded
W8 drop 0.5 m, 4 sub-steps: the tub's nearest to the ground = 0.242387   [0.03, 100.0] recorded
W8 drop 0.5 m, 4 sub-steps: travel past the upper stop = 0.0   [0.0, 0.03] recorded
W8 drop 0.5 m, 4 sub-steps: the hub furthest off its line = 5.25107e-05   [0.0, 0.03] recorded
W8 drop 0.5 m, 8 sub-steps (control): every state is finite recorded
W8 drop 0.5 m, 8 sub-steps (control): upward speed as a share of the impact speed = 0.13990225   [0.0, 1.05] recorded
W8 drop 0.5 m, 8 sub-steps (control): chassis height at the end = -0.0012649298   [-0.01, 0.01] recorded
W8 drop 0.5 m, 8 sub-steps (control): chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 0.5 m, 8 sub-steps (control): pitch at the end in degrees = 0.0014446325   [0.0, 0.5] recorded
W8 drop 0.5 m, 8 sub-steps (control): roll at the end in degrees = 2.4779788e-06   [0.0, 0.5] recorded
W8 drop 0.5 m, 8 sub-steps (control): the hub furthest off its line at the end = 4.7109115e-06   [0.0, 0.005] recorded
W8 drop 0.5 m, 8 sub-steps (control): the deepest a tyre centre went below its rest height = 0.004182875
W8 drop 0.5 m, 8 sub-steps (control): the tub's nearest to the ground = 0.2415328   [0.03, 100.0] recorded
W8 drop 0.5 m, 8 sub-steps (control): travel past the upper stop = 0.0   [0.0, 0.03] recorded
W8 drop 0.5 m, 8 sub-steps (control): the hub furthest off its line = 1.890256e-05   [0.0, 0.03] recorded
W8 drop 2.0 m, 2 sub-steps: every state is finite recorded
W8 drop 2.0 m, 2 sub-steps: upward speed as a share of the impact speed = 0.17794256   [0.0, 1.05] recorded
W8 drop 2.0 m, 2 sub-steps: chassis height at the end = -0.0047679543   [-0.01, 0.01] recorded
W8 drop 2.0 m, 2 sub-steps: chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 2.0 m, 2 sub-steps: pitch at the end in degrees = 0.005638038   [0.0, 0.5] recorded
W8 drop 2.0 m, 2 sub-steps: roll at the end in degrees = 0.0015071313   [0.0, 0.5] recorded
W8 drop 2.0 m, 2 sub-steps: the hub furthest off its line at the end = 1.1704917e-05   [0.0, 0.005] recorded
W8 drop 2.0 m, 2 sub-steps: the deepest a tyre centre went below its rest height = 0.025233686   [0.0, 0.05] recorded
W8 drop 2.0 m, 4 sub-steps: every state is finite recorded
W8 drop 2.0 m, 4 sub-steps: upward speed as a share of the impact speed = 0.16469987   [0.0, 1.05] recorded
W8 drop 2.0 m, 4 sub-steps: chassis height at the end = -0.0013046861   [-0.01, 0.01] recorded
W8 drop 2.0 m, 4 sub-steps: chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 2.0 m, 4 sub-steps: pitch at the end in degrees = 0.0014162222   [0.0, 0.5] recorded
W8 drop 2.0 m, 4 sub-steps: roll at the end in degrees = 1.9326144e-05   [0.0, 0.5] recorded
W8 drop 2.0 m, 4 sub-steps: the hub furthest off its line at the end = 3.7328364e-06   [0.0, 0.005] recorded
W8 drop 2.0 m, 4 sub-steps: the deepest a tyre centre went below its rest height = 0.007848829   [0.0, 0.05] recorded
W8 drop 2.0 m, 8 sub-steps (control): every state is finite recorded
W8 drop 2.0 m, 8 sub-steps (control): upward speed as a share of the impact speed = 0.2055622   [0.0, 1.05] recorded
W8 drop 2.0 m, 8 sub-steps (control): chassis height at the end = -0.0011588931   [-0.01, 0.01] recorded
W8 drop 2.0 m, 8 sub-steps (control): chassis speed at the end = 0.0   [0.0, 0.02] recorded
W8 drop 2.0 m, 8 sub-steps (control): pitch at the end in degrees = 0.0013482603   [0.0, 0.5] recorded
W8 drop 2.0 m, 8 sub-steps (control): roll at the end in degrees = 0.00012332009   [0.0, 0.5] recorded
W8 drop 2.0 m, 8 sub-steps (control): the hub furthest off its line at the end = 9.3031274e-05   [0.0, 0.005] recorded
W8 drop 2.0 m, 8 sub-steps (control): the deepest a tyre centre went below its rest height = 0.07900679
W8 drop 2.0 m, constraint hertz 30.0: every state is finite = true
W8 drop 2.0 m, constraint hertz 30.0: upward speed as a share of the impact speed = 0.16469993
W8 drop 2.0 m, constraint hertz 30.0: chassis height at the end = -0.0013046861
W8 drop 2.0 m, constraint hertz 30.0: the deepest a tyre centre went below its rest height = 0.007848769
W8 drop 2.0 m, constraint hertz 30.0: the tub's nearest to the ground = 0.13490754
W8 drop 2.0 m, constraint hertz 30.0: travel past the upper stop = 0.0
W8 drop 2.0 m, constraint hertz 30.0: the hub furthest off its line = 0.00017424057
W8 drop 2.0 m, constraint hertz 30.0: the hub furthest off its line at the end = 1.5050287e-05
W8 drop 2.0 m, constraint hertz 60.0: every state is finite = true
W8 drop 2.0 m, constraint hertz 60.0: upward speed as a share of the impact speed = 0.16469987
W8 drop 2.0 m, constraint hertz 60.0: chassis height at the end = -0.0013046861
W8 drop 2.0 m, constraint hertz 60.0: the deepest a tyre centre went below its rest height = 0.007848829
W8 drop 2.0 m, constraint hertz 60.0: the tub's nearest to the ground = 0.13491285
W8 drop 2.0 m, constraint hertz 60.0: travel past the upper stop = 0.0
W8 drop 2.0 m, constraint hertz 60.0: the hub furthest off its line = 0.00014750446
W8 drop 2.0 m, constraint hertz 60.0: the hub furthest off its line at the end = 3.7328364e-06
W8 drop 2.0 m, constraint hertz 120.0: every state is finite = true
W8 drop 2.0 m, constraint hertz 120.0: upward speed as a share of the impact speed = 0.16469987
W8 drop 2.0 m, constraint hertz 120.0: chassis height at the end = -0.0013046861
W8 drop 2.0 m, constraint hertz 120.0: the deepest a tyre centre went below its rest height = 0.007848829
W8 drop 2.0 m, constraint hertz 120.0: the tub's nearest to the ground = 0.13491285
W8 drop 2.0 m, constraint hertz 120.0: travel past the upper stop = 0.0
W8 drop 2.0 m, constraint hertz 120.0: the hub furthest off its line = 0.00014750446
W8 drop 2.0 m, constraint hertz 120.0: the hub furthest off its line at the end = 3.7328364e-06
W9 the reference's ride height after the settle = -0.0011600852
W9 step 1/15, 1 sub-steps: every state stays finite recorded
W9 step 1/15, 1 sub-steps: fastest chassis speed = 11.504117   [0.0, 60.0] recorded
W9 step 1/15, 1 sub-steps: fastest chassis rotation = 1.1823719   [0.0, 30.0] recorded
W9 step 1/15, 1 sub-steps: travel past the lower stop = 0.07264423   [-100.0, 0.1] recorded
W9 step 1/15, 1 sub-steps: travel past the upper stop, the bound being 0.1 = 0.10459611
W9 step 1/15, 1 sub-steps: known failure, still past the upper stop by more than 0.1 recorded
W9 step 1/15, 1 sub-steps: largest lean of the chassis from upright in degrees = 11.9086685
W9 step 1/15, 1 sub-steps: pitch at the end in degrees = 0.34998667   [0.0, 30.0] recorded
W9 step 1/15, 1 sub-steps: roll at the end in degrees = 1.5827565   [0.0, 30.0] recorded
W9 step 1/15, 1 sub-steps: ride height after the settle, from the fine reference = 0.29800484
W9 step 1/15, 1 sub-steps: speed after the throttle as a share of a t = 1.3298446
W9 step 1/15, 4 sub-steps: every state stays finite recorded
W9 step 1/15, 4 sub-steps: fastest chassis speed = 9.394073   [0.0, 60.0] recorded
W9 step 1/15, 4 sub-steps: fastest chassis rotation = 1.3489547   [0.0, 30.0] recorded
W9 step 1/15, 4 sub-steps: travel past the lower stop = -0.14869326   [-100.0, 0.1] recorded
W9 step 1/15, 4 sub-steps: travel past the upper stop = -0.019510493   [-100.0, 0.1] recorded
W9 step 1/15, 4 sub-steps: largest lean of the chassis from upright in degrees = 5.498896
W9 step 1/15, 4 sub-steps: pitch at the end in degrees = 0.022349976   [0.0, 30.0] recorded
W9 step 1/15, 4 sub-steps: roll at the end in degrees = 0.04991121   [0.0, 30.0] recorded
W9 step 1/15, 4 sub-steps: ride height after the settle, from the fine reference = 0.017369568   [0.0, 0.05] recorded
W9 step 1/15, 4 sub-steps: speed after the throttle as a share of a t = 1.0892223
W9 step 1/15, 8 sub-steps: every state stays finite recorded
W9 step 1/15, 8 sub-steps: fastest chassis speed = 9.261184   [0.0, 60.0] recorded
W9 step 1/15, 8 sub-steps: fastest chassis rotation = 0.8024513   [0.0, 30.0] recorded
W9 step 1/15, 8 sub-steps: travel past the lower stop = -0.14403075   [-100.0, 0.1] recorded
W9 step 1/15, 8 sub-steps: travel past the upper stop = -0.1032037   [-100.0, 0.1] recorded
W9 step 1/15, 8 sub-steps: largest lean of the chassis from upright in degrees = 5.334249
W9 step 1/15, 8 sub-steps: pitch at the end in degrees = 0.0058394307   [0.0, 30.0] recorded
W9 step 1/15, 8 sub-steps: roll at the end in degrees = 0.00825746   [0.0, 30.0] recorded
W9 step 1/15, 8 sub-steps: ride height after the settle, from the fine reference = 0.003444314   [0.0, 0.05] recorded
W9 step 1/15, 8 sub-steps: speed after the throttle as a share of a t = 1.0698366
W9 the reference's ride height after the settle = -0.0011600852
W9 step 1/30, 1 sub-steps: every state stays finite recorded
W9 step 1/30, 1 sub-steps: fastest chassis speed = 9.488809   [0.0, 60.0] recorded
W9 step 1/30, 1 sub-steps: fastest chassis rotation = 1.2811781   [0.0, 30.0] recorded
W9 step 1/30, 1 sub-steps: travel past the lower stop = -0.119865626   [-100.0, 0.1] recorded
W9 step 1/30, 1 sub-steps: travel past the upper stop = -0.04674682   [-100.0, 0.1] recorded
W9 step 1/30, 1 sub-steps: largest lean of the chassis from upright in degrees = 11.551982
W9 step 1/30, 1 sub-steps: pitch at the end in degrees = 0.0942597   [0.0, 30.0] recorded
W9 step 1/30, 1 sub-steps: roll at the end in degrees = 0.081811816   [0.0, 30.0] recorded
W9 step 1/30, 1 sub-steps: ride height after the settle, from the fine reference = 0.0730207
W9 step 1/30, 1 sub-steps: speed after the throttle as a share of a t = 1.102178
W9 step 1/30, 4 sub-steps: every state stays finite recorded
W9 step 1/30, 4 sub-steps: fastest chassis speed = 8.77011   [0.0, 60.0] recorded
W9 step 1/30, 4 sub-steps: fastest chassis rotation = 0.78566873   [0.0, 30.0] recorded
W9 step 1/30, 4 sub-steps: travel past the lower stop = -0.14600743   [-100.0, 0.1] recorded
W9 step 1/30, 4 sub-steps: travel past the upper stop = -0.12700984   [-100.0, 0.1] recorded
W9 step 1/30, 4 sub-steps: largest lean of the chassis from upright in degrees = 3.5060425
W9 step 1/30, 4 sub-steps: pitch at the end in degrees = 0.005679833   [0.0, 30.0] recorded
W9 step 1/30, 4 sub-steps: roll at the end in degrees = 0.005785226   [0.0, 30.0] recorded
W9 step 1/30, 4 sub-steps: ride height after the settle, from the fine reference = 0.0034378767   [0.0, 0.05] recorded
W9 step 1/30, 4 sub-steps: speed after the throttle as a share of a t = 1.0254058
W9 step 1/30, 8 sub-steps: every state stays finite recorded
W9 step 1/30, 8 sub-steps: fastest chassis speed = 8.699455   [0.0, 60.0] recorded
W9 step 1/30, 8 sub-steps: fastest chassis rotation = 0.7949711   [0.0, 30.0] recorded
W9 step 1/30, 8 sub-steps: travel past the lower stop = -0.14582603   [-100.0, 0.1] recorded
W9 step 1/30, 8 sub-steps: travel past the upper stop = -0.14273372   [-100.0, 0.1] recorded
W9 step 1/30, 8 sub-steps: largest lean of the chassis from upright in degrees = 3.6462595
W9 step 1/30, 8 sub-steps: pitch at the end in degrees = 0.0014639888   [0.0, 30.0] recorded
W9 step 1/30, 8 sub-steps: roll at the end in degrees = 0.00019441573   [0.0, 30.0] recorded
W9 step 1/30, 8 sub-steps: ride height after the settle, from the fine reference = 1.4424324e-05   [0.0, 0.05] recorded
W9 step 1/30, 8 sub-steps: speed after the throttle as a share of a t = 1.0155784
W9 the reference's ride height after the settle = -0.0011600852
W9 step 1/60, 1 sub-steps: every state stays finite recorded
W9 step 1/60, 1 sub-steps: fastest chassis speed = 8.763775   [0.0, 60.0] recorded
W9 step 1/60, 1 sub-steps: fastest chassis rotation = 0.8735106   [0.0, 30.0] recorded
W9 step 1/60, 1 sub-steps: travel past the lower stop = -0.14610076   [-100.0, 0.1] recorded
W9 step 1/60, 1 sub-steps: travel past the upper stop = -0.12677388   [-100.0, 0.1] recorded
W9 step 1/60, 1 sub-steps: largest lean of the chassis from upright in degrees = 2.8040035
W9 step 1/60, 1 sub-steps: pitch at the end in degrees = 0.022517182   [0.0, 30.0] recorded
W9 step 1/60, 1 sub-steps: roll at the end in degrees = 0.01496553   [0.0, 30.0] recorded
W9 step 1/60, 1 sub-steps: ride height after the settle, from the fine reference = 0.017354965   [0.0, 0.02] recorded
W9 step 1/60, 1 sub-steps: speed after the throttle as a share of a t = 1.0237167   [0.9, 1.1] recorded
W9 step 1/60, 4 sub-steps: every state stays finite recorded
W9 step 1/60, 4 sub-steps: fastest chassis speed = 8.572489   [0.0, 60.0] recorded
W9 step 1/60, 4 sub-steps: fastest chassis rotation = 0.7758999   [0.0, 30.0] recorded
W9 step 1/60, 4 sub-steps: travel past the lower stop = -0.14709924   [-100.0, 0.1] recorded
W9 step 1/60, 4 sub-steps: travel past the upper stop = -0.15094191   [-100.0, 0.1] recorded
W9 step 1/60, 4 sub-steps: largest lean of the chassis from upright in degrees = 2.8507364
W9 step 1/60, 4 sub-steps: pitch at the end in degrees = 0.001430104   [0.0, 30.0] recorded
W9 step 1/60, 4 sub-steps: roll at the end in degrees = 1.9753677e-05   [0.0, 30.0] recorded
W9 step 1/60, 4 sub-steps: ride height after the settle, from the fine reference = 1.4424324e-05   [0.0, 0.02] recorded
W9 step 1/60, 4 sub-steps: speed after the throttle as a share of a t = 1.0050077   [0.9, 1.1] recorded
W9 step 1/60, 8 sub-steps: every state stays finite recorded
W9 step 1/60, 8 sub-steps: fastest chassis speed = 8.571254   [0.0, 60.0] recorded
W9 step 1/60, 8 sub-steps: fastest chassis rotation = 0.79136246   [0.0, 30.0] recorded
W9 step 1/60, 8 sub-steps: travel past the lower stop = -0.1468602   [-100.0, 0.1] recorded
W9 step 1/60, 8 sub-steps: travel past the upper stop = -0.15231127   [-100.0, 0.1] recorded
W9 step 1/60, 8 sub-steps: largest lean of the chassis from upright in degrees = 3.0304112
W9 step 1/60, 8 sub-steps: pitch at the end in degrees = 0.0013991457   [0.0, 30.0] recorded
W9 step 1/60, 8 sub-steps: roll at the end in degrees = 0.00018407257   [0.0, 30.0] recorded
W9 step 1/60, 8 sub-steps: ride height after the settle, from the fine reference = 5.9604645e-08   [0.0, 0.02] recorded
W9 step 1/60, 8 sub-steps: speed after the throttle as a share of a t = 1.004661   [0.9, 1.1] recorded
W9 the reference's ride height after the settle = -0.0011600852
W9 step 1/120, 1 sub-steps: every state stays finite recorded
W9 step 1/120, 1 sub-steps: fastest chassis speed = 8.585072   [0.0, 60.0] recorded
W9 step 1/120, 1 sub-steps: fastest chassis rotation = 0.92428094   [0.0, 30.0] recorded
W9 step 1/120, 1 sub-steps: travel past the lower stop = -0.14777523   [-100.0, 0.1] recorded
W9 step 1/120, 1 sub-steps: travel past the upper stop = -0.15247658   [-100.0, 0.1] recorded
W9 step 1/120, 1 sub-steps: largest lean of the chassis from upright in degrees = 2.8200836
W9 step 1/120, 1 sub-steps: pitch at the end in degrees = 0.005236381   [0.0, 30.0] recorded
W9 step 1/120, 1 sub-steps: roll at the end in degrees = 0.0007776233   [0.0, 30.0] recorded
W9 step 1/120, 1 sub-steps: ride height after the settle, from the fine reference = 0.0034391284   [0.0, 0.02] recorded
W9 step 1/120, 1 sub-steps: speed after the throttle as a share of a t = 1.0056354   [0.9, 1.1] recorded
W9 step 1/120, 4 sub-steps: every state stays finite recorded
W9 step 1/120, 4 sub-steps: fastest chassis speed = 8.534429   [0.0, 60.0] recorded
W9 step 1/120, 4 sub-steps: fastest chassis rotation = 0.81032085   [0.0, 30.0] recorded
W9 step 1/120, 4 sub-steps: travel past the lower stop = -0.14684282   [-100.0, 0.1] recorded
W9 step 1/120, 4 sub-steps: travel past the upper stop = -0.152353   [-100.0, 0.1] recorded
W9 step 1/120, 4 sub-steps: largest lean of the chassis from upright in degrees = 2.8037243
W9 step 1/120, 4 sub-steps: pitch at the end in degrees = 0.0014188065   [0.0, 30.0] recorded
W9 step 1/120, 4 sub-steps: roll at the end in degrees = 3.6952442e-05   [0.0, 30.0] recorded
W9 step 1/120, 4 sub-steps: ride height after the settle, from the fine reference = 1.4901161e-06   [0.0, 0.02] recorded
W9 step 1/120, 4 sub-steps: speed after the throttle as a share of a t = 1.0024829   [0.9, 1.1] recorded
W9 step 1/120, 8 sub-steps: every state stays finite recorded
W9 step 1/120, 8 sub-steps: fastest chassis speed = 8.534538   [0.0, 60.0] recorded
W9 step 1/120, 8 sub-steps: fastest chassis rotation = 0.8152513   [0.0, 30.0] recorded
W9 step 1/120, 8 sub-steps: travel past the lower stop = -0.14662455   [-100.0, 0.1] recorded
W9 step 1/120, 8 sub-steps: travel past the upper stop = -0.15098472   [-100.0, 0.1] recorded
W9 step 1/120, 8 sub-steps: largest lean of the chassis from upright in degrees = 2.912688
W9 step 1/120, 8 sub-steps: pitch at the end in degrees = 0.0014670511   [0.0, 30.0] recorded
W9 step 1/120, 8 sub-steps: roll at the end in degrees = 0.0003215068   [0.0, 30.0] recorded
W9 step 1/120, 8 sub-steps: ride height after the settle, from the fine reference = 7.748604e-07   [0.0, 0.02] recorded
W9 step 1/120, 8 sub-steps: speed after the throttle as a share of a t = 1.0017818   [0.9, 1.1] recorded
W9 the reference's ride height after the settle = -0.0011600852
W9 step 1/240, 1 sub-steps: every state stays finite recorded
W9 step 1/240, 1 sub-steps: fastest chassis speed = 8.537772   [0.0, 60.0] recorded
W9 step 1/240, 1 sub-steps: fastest chassis rotation = 0.9009172   [0.0, 30.0] recorded
W9 step 1/240, 1 sub-steps: travel past the lower stop = -0.1465729   [-100.0, 0.1] recorded
W9 step 1/240, 1 sub-steps: travel past the upper stop = -0.15335687   [-100.0, 0.1] recorded
W9 step 1/240, 1 sub-steps: largest lean of the chassis from upright in degrees = 3.0017226
W9 step 1/240, 1 sub-steps: pitch at the end in degrees = 0.0014203786   [0.0, 30.0] recorded
W9 step 1/240, 1 sub-steps: roll at the end in degrees = 0.00012678772   [0.0, 30.0] recorded
W9 step 1/240, 1 sub-steps: ride height after the settle, from the fine reference = 1.4722347e-05   [0.0, 0.02] recorded
W9 step 1/240, 1 sub-steps: speed after the throttle as a share of a t = 1.0014865   [0.9, 1.1] recorded
W9 step 1/240, 4 sub-steps: every state stays finite recorded
W9 step 1/240, 4 sub-steps: fastest chassis speed = 8.527351   [0.0, 60.0] recorded
W9 step 1/240, 4 sub-steps: fastest chassis rotation = 0.8668784   [0.0, 30.0] recorded
W9 step 1/240, 4 sub-steps: travel past the lower stop = -0.14585046   [-100.0, 0.1] recorded
W9 step 1/240, 4 sub-steps: travel past the upper stop = -0.15021576   [-100.0, 0.1] recorded
W9 step 1/240, 4 sub-steps: largest lean of the chassis from upright in degrees = 3.1286893
W9 step 1/240, 4 sub-steps: pitch at the end in degrees = 0.0014067618   [0.0, 30.0] recorded
W9 step 1/240, 4 sub-steps: roll at the end in degrees = 0.0001112085   [0.0, 30.0] recorded
W9 step 1/240, 4 sub-steps: ride height after the settle, from the fine reference = 0.0   [0.0, 0.02] recorded
W9 step 1/240, 4 sub-steps: speed after the throttle as a share of a t = 1.0016563   [0.9, 1.1] recorded
W9 step 1/240, 8 sub-steps: every state stays finite recorded
W9 step 1/240, 8 sub-steps: fastest chassis speed = 8.527309   [0.0, 60.0] recorded
W9 step 1/240, 8 sub-steps: fastest chassis rotation = 0.8801106   [0.0, 30.0] recorded
W9 step 1/240, 8 sub-steps: travel past the lower stop = -0.14575265   [-100.0, 0.1] recorded
W9 step 1/240, 8 sub-steps: travel past the upper stop = -0.1500248   [-100.0, 0.1] recorded
W9 step 1/240, 8 sub-steps: largest lean of the chassis from upright in degrees = 3.188254
W9 step 1/240, 8 sub-steps: pitch at the end in degrees = 0.0013843272   [0.0, 30.0] recorded
W9 step 1/240, 8 sub-steps: roll at the end in degrees = 8.5720094e-05   [0.0, 30.0] recorded
W9 step 1/240, 8 sub-steps: ride height after the settle, from the fine reference = 5.9604645e-08   [0.0, 0.02] recorded
W9 step 1/240, 8 sub-steps: speed after the throttle as a share of a t = 1.0016364   [0.9, 1.1] recorded
W9 step 1/1000, 1 sub-steps: every state stays finite recorded
W9 step 1/1000, 1 sub-steps: fastest chassis speed = 8.529495   [0.0, 60.0] recorded
W9 step 1/1000, 1 sub-steps: fastest chassis rotation = 0.8961461   [0.0, 30.0] recorded
W9 step 1/1000, 1 sub-steps: travel past the lower stop = -0.14590366   [-100.0, 0.1] recorded
W9 step 1/1000, 1 sub-steps: travel past the upper stop = -0.15088096   [-100.0, 0.1] recorded
W9 step 1/1000, 1 sub-steps: largest lean of the chassis from upright in degrees = 3.2972877
W9 step 1/1000, 1 sub-steps: pitch at the end in degrees = 0.0013572968   [0.0, 30.0] recorded
W9 step 1/1000, 1 sub-steps: roll at the end in degrees = 8.44053e-05   [0.0, 30.0] recorded
W9 step 1/1000, 1 sub-steps: ride height after the settle, from the fine reference = 2.9802322e-07   [0.0, 0.02] recorded
W9 step 1/1000, 1 sub-steps: speed after the throttle as a share of a t = 1.0015709   [0.9, 1.1] recorded
W9 speed at rest after 2 s at a step of 1 ms = 0.0   [0.0, 0.005] recorded
W9 the comparison sees +0 and -0 as different recorded
W9 the same drive twice agrees in every component of every transform recorded
W9 finding: this drive agrees between 1 worker and 4 recorded
W9 workers: touching contacts after a second with one worker, at least = 2406.0   [800.0, 1000000000.0] recorded
W9 workers: touching contacts after a second with four, at least = 2406.0   [800.0, 1000000000.0] recorded
W9 workers: steps with contacts enough to split between four workers = 180.0
W9 workers: of them, steps with more tasks with four workers than with one = 180.0
W9 workers: there were such steps, and every one of them had more tasks with four workers than with one recorded
W9 workers: the same crowd with four workers and one agrees in every body's transform, bit for bit recorded
W10.1 sphere: every state is finite recorded
W10.1 sphere: the measured speed at the start of the ten seconds, the denominator of the loss = 14.983738
W10.1 sphere: the start speed's share of 15 m/s = 0.99891585   [0.97, 1.03] recorded
W10.1 sphere: the speed lost or gained in ten seconds as a share of the start speed = 3.3020973e-05   [0.0, 0.03] recorded
W10.1 sphere: vertical chassis acceleration, rms over the ten seconds = 0.010949301   [0.0, 0.5] recorded
W10.1 sphere: vertical chassis acceleration, rms after the first of them = 0.011037559
W10.1 sphere, cold launch: every state is finite = true
W10.1 sphere, cold launch: the speed lost in ten seconds as a share of 15 m/s = 0.0011361241
W10.1 sphere, cold launch: vertical chassis acceleration, rms over the whole run = 0.57259816
W10.1 sphere, cold launch: vertical chassis acceleration, rms after the first second = 0.010311067
W10.1 prism of 32 sides: every state is finite = true
W10.1 prism of 32 sides: the speed lost in ten seconds as a share of 15 m/s = 0.7365394
W10.1 prism of 32 sides: vertical chassis acceleration, rms over the whole run = 3.032117
W10.1 prism of 32 sides: vertical chassis acceleration, rms after the first second = 2.8100746
W10.1 prism of 16 sides: every state is finite = true
W10.1 prism of 16 sides: the speed lost in ten seconds as a share of 15 m/s = 0.9979771
W10.1 prism of 16 sides: vertical chassis acceleration, rms over the whole run = 3.3115788
W10.1 prism of 16 sides: vertical chassis acceleration, rms after the first second = 2.3993413
W10.2 the deceleration 0.015 g predicts = 0.14715001
W10.2 the deceleration of the coast = 0.14624064
W10.2 the deceleration as a share of 0.015 g = 0.9938201   [0.7, 1.3] recorded
W10 standstill steering, sphere: the left front wheel's steering angle, degrees = -26.415163
W10 standstill steering, sphere: heading change, degrees = -0.01025684
W10 standstill steering, sphere: the chassis' drift = 0.0012200465
W10 standstill steering, prism of 32 sides: the left front wheel's steering angle, degrees = -22.091343
W10 standstill steering, prism of 32 sides: heading change, degrees = 0.05576959
W10 standstill steering, prism of 32 sides: the chassis' drift = 0.03662968
W10 standstill steering, prism of 16 sides: the left front wheel's steering angle, degrees = -22.371618
W10 standstill steering, prism of 16 sides: heading change, degrees = 0.31092355
W10 standstill steering, prism of 16 sides: the chassis' drift = 0.06948162
W11.1 wall 0.05 m at 25 m/s: every state is finite recorded
W11.1 wall: the chassis' furthest reach past the near face = -1.9073486e-06   [-100.0, 0.05] recorded
W11.1 wall: the car reaches the wall recorded
W11.1 wall: the chassis' furthest reach past the far face = -0.050001144   [-100.0, 0.0] recorded
W11.1 wall: the tyres' furthest reach past the far face = -0.045000076   [-100.0, 0.0] recorded
W11.1 wall: the chassis' furthest reach past the near face = -1.9073486e-06
W11.1 wall: the tyres' furthest reach past the near face = 0.0049991608
W11.2 strip 0.02 m at 25 m/s: every state is finite recorded
W11.2 strip: the left rear wheel's distance past the strip's far edge, at the end = 65.111465   [1.0, 1000.0] recorded
W11.2 strip: the right rear wheel's distance past the strip's far edge, at the end = 65.10861   [1.0, 1000.0] recorded
W11.2 strip: the forward speed after, as a share of before = 0.82573706
W11.2 strip: lean at the end in degrees = 0.01978234   [0.0, 10.0] recorded
W11.3 step: the car climbed it at some step of the run = false
W11.3 step: the speed it arrived at, just before a tyre reached the face = 7.9954157
W11.3 step: how far from the step's centre line it arrived = -0.0055106715
W11.3 step: wheels on top of it at the end = 0.0
W11.3 step: the chassis' front past the step's face at the end = -1.9169426
W11.3 step: the car's speed at the end = 0.89287585
W11.3 step: the highest speed in the last two seconds = 0.8930448
W11.3 step: how far past the step's face the chassis' front ever got = 2.860014
W11.3 step 0.25 m at 8 m/s: every state is finite recorded
W11.3 step: the car reached the step recorded
W11.3 step: known failure, the car neither climbed it nor was at rest over the last two seconds recorded
W11.3 step: the deepest a tyre went into it = 0.0066211224   [0.0, 0.05] recorded
W11.1 wall 0.05 m at 25 m/s: every state is finite recorded
W11.1 wall: the chassis' furthest reach past the near face = 0.3138199   [-100.0, 0.05] recorded
W11.1 wall: the car reaches the wall recorded
W11.1 wall: the chassis' furthest reach past the far face = 0.26382065   [-100.0, 0.0] recorded
W11.1 wall: the tyres' furthest reach past the far face = -0.021429062   [-100.0, 0.0] recorded
W11.1 wall: the chassis' furthest reach past the near face = 0.3138199
W11.1 wall: the tyres' furthest reach past the near face = 0.028570175
W11.2 strip 0.02 m at 25 m/s: every state is finite recorded
W11.2 strip: the left rear wheel's distance past the strip's far edge, at the end = 78.47446   [1.0, 1000.0] recorded
W11.2 strip: the right rear wheel's distance past the strip's far edge, at the end = 78.46817   [1.0, 1000.0] recorded
W11.2 strip: the forward speed after, as a share of before = 0.9971047
W11.2 strip: lean at the end in degrees = 0.16071254   [0.0, 10.0] recorded
W11.3 step: the car climbed it at some step of the run = true
W11.3 step: the speed it arrived at, just before a tyre reached the face = 7.9954057
W11.3 step: how far from the step's centre line it arrived = -0.006562695
W11.3 step: wheels on top of it at the end = 4.0
W11.3 step: the chassis' front past the step's face at the end = 12.381645
W11.3 step: the car's speed at the end = 0.86747473
W11.3 step: the highest speed in the last two seconds = 0.86747473
W11.3 step: how far past the step's face the chassis' front ever got = 12.381645
W11.3 step 0.25 m at 8 m/s: every state is finite recorded
W11.3 step: the car reached the step recorded
W11.3 step: known failure, the car neither climbed it nor was at rest over the last two seconds recorded
W11.3 step: the deepest a tyre went into it = 0.08246791   [0.0, 0.05] recorded
W12 static tipping angle in degrees, atan(half track / centre height) = 49.543457
W12 stable at 30 degrees: the lean in degrees = 2.2540302   [0.0, 60.0] recorded
W12 stable at 30 degrees: the drift over the whole run = 0.011777166   [0.0, 0.05] recorded
W12 stable at 30 degrees: the drift after the first second = 0.0
W12 every bank's run stays finite recorded
W12 the car tips over by 85 degrees recorded
W12 the angle the car tips at, in degrees = 44.6875
W12 that angle as a share of the static angle = 0.9019859
W12 the angle the car tips at, in degrees = 44.6875   [39.134766, 50.043457] recorded
W5.1 the inner wheel's angle in degrees at half a second = 34.999973   [33.999992, 35.999992] recorded
W5.1 the outer wheel's angle in degrees at half a second = 26.414692
W5.1 the outer wheel's angle in degrees it is asked for = 26.414724
W5.1 the inner wheel's angle in degrees at the end of the run = 35.000454   [33.999992, 35.999992] recorded
W5.1 the chassis' furthest displacement in metres = 0.0015671373   [0.0, 0.02] recorded
W5.2 the bicycle's curvature per metre = 0.113276355
W5.2 the window holds every step of its seconds recorded
W5.2 the corner's mean yaw rate over speed, per metre = 0.10919648   [0.10421424, 0.12233847] recorded
W5.2 a right command turns about the world's up the negative way, towards -x recorded
W5.2 the outward roll in degrees = 1.1733563
W5.2 the car rolls outward, its left side down, in a right turn recorded
W5.2 control, parallel steering: the curvature as a share of the bicycle's, less one = -0.050682485
W5.2 Ackermann steering: the curvature as a share of the bicycle's, less one = -0.03601706
W5.3 the sideways impulse over the 1.5 s up to 1.5 s as a share of mu times the normal impulses = 0.61363703
W5.3 speed lost by 1.5 s in m/s = 2.4307756
W5.3 slip angle at 1.5 s in degrees = 22.07028
W5.3 the sideways impulse over the 1.5 s up to 3.0 s as a share of mu times the normal impulses = 0.74089485
W5.3 speed lost by 3.0 s in m/s = 8.053034
W5.3 slip angle at 3.0 s in degrees = 18.282364
W5.3 the sideways impulse over the 1.5 s up to 4.5 s as a share of mu times the normal impulses = 0.35749233
W5.3 speed lost by 4.5 s in m/s = 8.656349
W5.3 slip angle at 4.5 s in degrees = 8.058022
W5.3 the bicycle would ask a lateral acceleration, in m/s^2 = 16.311794
W5.3 seconds until the yaw rate is half the bicycle's at the first speed = 0.53333336
W5.3 the chassis touches nothing, so every step's ground force is the wheels' recorded
W5.3 the windows of six steps = 265.0
W5.3 the most of the tyres' friction any window used, as a share = 0.90689737   [0.0, 1.05] recorded
W5.3 the most sideways acceleration a window gave, in m/s^2 = 6.137351
W5.3 the tyres' limit, mu g, in m/s^2 = 7.6518
W5.3 the sideways impulse over the first 1.5 s as a share of mu times the normal impulses = 0.61363703   [0.8, 1.05] known failure recorded
W5.3 the springs' roll at the tyres' limit in degrees = 3.388445
W5.3 the outward roll over [0.5, 1.5] s in degrees = 3.6008291   [2.0330667, 4.743823] recorded
W5.3 the chassis' greatest tilt in degrees = 3.945509   [0.0, 20.0] recorded
W6.1 the wheels meet the ridge recorded
W6.1 the most any hub rose, in metres = 0.103548944   [0.085, 0.115] recorded
W6.1 the least any hub's peak rise was, in metres = 0.10224065   [0.085, 0.115] recorded
W6.1 the most any wheel's travel went past its static travel, in metres = 0.0480823   [-1.0, 0.115] recorded
W6.1 the least any wheel's travel went past its static travel, in metres = 0.031429186
W6.1 the front wheels' peak travels differ by, in metres = 1.2367964e-05   [0.0, 0.005] recorded
W6.1 the rear wheels' peak travels differ by, in metres = 1.321733e-05   [0.0, 0.005] recorded
W6.1 the rear axle's peak travel differs from the front's by, in metres = 0.01661165   [0.0, 0.03] recorded
W6.1 the chassis touches no wheel recorded
W6.1 the tub's least clearance over the ridge, in metres = 0.1615682   [0.1, 1000000000.0] recorded
W6.1 the chassis' greatest pitch in degrees = 2.8448749   [0.0, 4.0] recorded
W6.1 speed lost over the run, in m/s = 1.321603
W6.1 the speed at the end over the speed before = 0.5594095   [0.0, 1.01] recorded
W6.1 the chassis' height off its static, 2 s after the last wheel left, in metres = 0.0042812824   [0.0, 0.01] recorded
W6.1 the fastest any wheel's travel moved then, in m/s = 0.0001052018   [0.0, 0.02] recorded
W6.1 the crossings of the static height since the last wheel left = 2.0   [0.0, 3.0] recorded
W6.1 seconds the ridge was under a wheel = 1.8166671
W6.2 the stroke's end along the suspension, in metres = 0.26212254
W6.2 the most any wheel's travel went past the stroke's end, in metres = 0.015474796
W6.2 the wheels meet the ridge recorded
W6.2 every dynamic state of every sample is finite recorded
W6.2 the most any hub rose, in metres = 0.71400595
W6.2 the most any hub was off its suspension line, in metres = 0.1992377
W6.2 speed lost over the run, in m/s = 7.9465175
W6.2 the most any hub was off its line after 2 s past the ridge, in metres = 3.0428995e-05   [0.0, 0.005] recorded
W6.2 the chassis' greatest lean from level, in degrees = 15.487371
W6.2 no wheel's travel went past the stroke's end by more than the stop's give, in metres = 0.015474796   [-1000000000.0, 0.03] recorded
W6.2 the stroke's end is reached within 5 mm, the most any wheel's travel went past it, in metres = 0.015474796   [-0.005, 1000000000.0] recorded
W6.3 0.15 m: the reference run is the diagonal crossing (1 if so): a clean reference, both diagonal wheels on their steps at once, the other two on none, the front-right wheel's own step well behind = 1.0
W6.3 0.15 m: the shipped run is the same crossing (1 if so) = 1.0
W6.3 0.15 m: seconds the front-right wheel had settled from its own step = 0.7999997
W6.3 0.15 m: the four contact loads at the reference over the car's weight = 0.9998387
W6.3 0.15 m: the springs' share each other wheel would keep = -0.20729113
W6.3 0.15 m: the share the other two wheels keep once the car has rocked to rest = 0.0
W6.3 0.15 m: the least share of its static load any wheel kept, from the contact loads of one sub-step = 0.21456845
W6.3 0.15 m: the wheel that kept the least (0 front left, 1 front right, 2 rear left, 3 rear right) = 2.0
W6.3 0.15 m: the second the least share was at = 6.05
W6.3 0.15 m: the most the front-left hub rose = 0.04048139
W6.3 0.15 m: the most the rear-right hub rose = 0.04406038
W6.3 0.15 m: the chassis' greatest tilt in degrees, one sub-step = 4.0041366
W6.3 0.15 m: the chassis' greatest tilt in degrees, shipped step = 4.0160522
W6.3 0.15 m: shipped step, samples of the crossing in which a wheel bore on nothing = 0.0
W6.3 0.15 m: shipped step, the second of the first of them = -1.0
W6.3 0.15 m: shipped step, the wheel off the ground the most (0 front left, 1 front right, 2 rear left, 3 rear right) = 0.0
W6.3 0.15 m: shipped step, the samples it was off the ground = 0.0
W6.3 0.15 m: the car's speed at the end in m/s = 0.19665064
W6.3 0.15 m: the chassis' distance along the road at the end in metres = 9.561344
W6.3 0.06 m: the reference run is the diagonal crossing (1 if so): a clean reference, both diagonal wheels on their steps at once, the other two on none, the front-right wheel's own step well behind = 1.0
W6.3 0.06 m: the shipped run is the same crossing (1 if so) = 1.0
W6.3 0.06 m: seconds the front-right wheel had settled from its own step = 0.7000003
W6.3 0.06 m: the four contact loads at the reference over the car's weight = 0.9998387
W6.3 0.06 m: the springs' share each other wheel would keep = 0.5170836
W6.3 0.06 m: the share the other two wheels keep once the car has rocked to rest = 0.68998605
W6.3 0.06 m: the least share of its static load any wheel kept, from the contact loads of one sub-step = 0.17292686
W6.3 0.06 m: the wheel that kept the least (0 front left, 1 front right, 2 rear left, 3 rear right) = 2.0
W6.3 0.06 m: the second the least share was at = 5.566667
W6.3 0.06 m: the most the front-left hub rose = 0.055102378
W6.3 0.06 m: the most the rear-right hub rose = 0.058315963
W6.3 0.06 m: the chassis' greatest tilt in degrees, one sub-step = 1.8170385
W6.3 0.06 m: the chassis' greatest tilt in degrees, shipped step = 1.7746471
W6.3 0.06 m: shipped step, samples of the crossing in which a wheel bore on nothing = 1.0
W6.3 0.06 m: shipped step, the second of the first of them = 6.3
W6.3 0.06 m: shipped step, the wheel off the ground the most (0 front left, 1 front right, 2 rear left, 3 rear right) = 0.0
W6.3 0.06 m: shipped step, the samples it was off the ground = 1.0
W6.3 0.06 m: the car's speed at the end in m/s = 1.107838
W6.3 0.06 m: the chassis' distance along the road at the end in metres = 15.8488865
W6.3 the reference run is the diagonal crossing, on the steps' own contacts recorded
W6.3 the shipped run is the same crossing recorded
W6.3 the least share of its static load any wheel keeps, from the contact loads of one sub-step = 0.17292686   [0.1, 1000000000.0] recorded
W6.3 the chassis' greatest tilt at the shipped step in degrees = 1.7746471   [0.0, 6.0] recorded
W7 all four wheels were on the patch and nothing else recorded
W7 the last wheel left the patch and a full second of the run follows recorded
W7 before: all four wheels bore on the ground around the patch, for at least six steps recorded
W7 the chassis touches nothing in any measured window, so the ground force is the wheels' recorded
W7 before window in seconds = 0.13333333
W7 the bicycle's lateral acceleration there in m/s^2 = 3.6433842
W7 before: the lateral acceleration as a share of the bicycle's = 1.0037353   [0.7, 1.05] recorded
W7 the patch's limit in m/s^2 = 3.0607202
W7 on: the length of the window in seconds = 0.79999995   [0.3, 1000000000.0] recorded
W7 on: the lateral acceleration as a share of the patch's limit = 0.7882604   [0.8, 1.2] known failure recorded
W7 on: the most any window of six steps gave, as a share of the patch's limit = 0.79124683   [0.0, 1.2] recorded
W7 the steady yaw rate before the patch in rad/s = 0.6413787
W7 exit and recovery: the peak yaw rate as a share of the steady one before = 1.0083262   [0.0, 1.5] recorded
W7 the greatest roll in degrees from the start of the before window = 2.0771081   [0.0, 12.0] recorded
W7 the side-slip at the end of recovery in degrees = 4.2115936   [0.0, 5.0] recorded
W7 the greatest angular velocity in rad/s = 0.6469286   [0.0, 3.0] recorded
W7 variant: the ground's friction reads back as it was set recorded
W7 variant: the chassis touches nothing in any measured window, so the ground force is the wheels' recorded
W7 variant: the grip the step after the switch used, as a share of the new friction's = 0.78461844   [0.0, 1.05] recorded
W7 variant: the grip the six steps after the switch used, as a share of the new friction's = 0.8018922   [0.0, 1.05] recorded
W7 variant: the lateral acceleration 0.2 s to 1.0 s after the switch as a share of the new limit = 0.85516566   [0.8, 1.2] recorded
W7 variant: the greatest roll in degrees = 2.0433257   [0.0, 12.0] recorded
```
- astra review: round 1 (01MA1NF21P…) ready after fixes: per-assertion mutations, P3/P7 measurements, W3.2 exception, braking comment and rear-only lock hold, two Evidence corrections; round 2 (01MA1P2AEE…) resolved all but the P3 per-test figures and car_test timing end, fixed in ee0c9846 and checked by the lead against logs H, I and J2
- merged as #118, CI green in 6m44s; local gate on the merged tree: check 0, test 997/0, box3d-test 118/0

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision → D-M2X3COGVGUWEQ44E: W's theory takes the vehicle, not the spec, wherever a mount, the placement offset or the mass's place matters; spec-only functions stay for the centred car's whole-car figures (mass, wheelbase, front share, bicycle). Read if: adding a theory function or reading a corner in a fixture.
- [x] decision → D-5WLDO5DE7AMTP4FL: the 4x4's tipping is one bank per side (a signed bank, the side the car goes over toward checked); its static angle is atan(distance from the whole car's centre to that side's hubs / centre height), 49.78 degrees toward +x and 48.02 toward -x. Read if: judging W12 on the 4x4.
- [x] decision → D-IPOZ2AHEAOTCCSHW: `classic_fixture::the_4x4` and `w_4x4` are the one way every row task gets the 4x4; game_fixture and step_rate_test no longer keep their own.
- [x] learning → L-VTW2XTKXRWXHV4DU: the 4x4's rear brake is nearly at its lock at the full pedal on one side: lock hold +21.4 N m for RL but -25.9 N m for RR, and the margin at pedal 1.0 is 0.0071 for RL and 0.0703 for RR. The centred box car has one margin for both rear wheels, so it cannot show that the two sides differ. Read if: W3.2 or the lock rows on the 4x4.
- [x] dropped: the golden-oracle point is in D-M2X3COGVGUWEQ44E; the rest reports no friction to record. Learning: five dimensions. Correctness: the oracle for off-centre theory has to come from golden's chassis and shares, not from the code under test, or the check is a tautology; the bounds then come from the rig's agreement with golden. Development friction: a fixture that reads the corner from the vehicle (`car::corner`) cannot be given a centred one by accident, which the 12 `Corner.derive` sites in the fixtures invited. Toolchain: pomar's checks caught every slip here (f64 literals into f32, bare bool arguments, unused lets). Performance, FFI and the Box3D separation: none touched; the Box3D tests (118) pass unchanged.
- [x] learning → L-RJFQNZ2CV56E63KG: a theory reformulated per corner instead of per axle moves a ratio-minus-one figure in its last digits (W3.2 box car 0.0423913 to 0.04239154, two ulps of the ratio). A "figure equals baseline" criterion on such a figure needs a tolerance of a few ulps, or the old arithmetic kept for the centred car.
- [x] dropped: T6 (box-car-removal) in W-ON-4X4.md already removes it. Backlog: `suspension::Corner.derive` (centred mounts) now only stays for T6; remove it with the box car's own expectations.
- [x] dropped: done in this task and approved by the lead (see Evidence). Backlog: pilot_test, game_test and overlay_reading_test also called game_fixture::the_4x4 and were moved to classic_fixture::the_4x4, outside P8's list.
- [x] process → the drive's common coder rules now say that a mechanical bulk edit goes through Edit with replace_all, or is described for the lead to make: I appended with a heredoc (classic_fixture) and a sed-style replace (tilt_fixture) and spliced the Goose capture into this file with shell, against the Edit-only rule; the work was mechanical and was checked by pomar check and the full run.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 goose_parity capture verified whole: 22 ids, each with run and ok lines, every label prefix present, 22 passed; /scratch/agent1/darg/w-harness-4x4/goose_parity.txt
- 2026-12-17 fixtures moved off Corner.derive, theory takes the vehicle; classic_theory_test passes (9 tests)
- 2026-12-17 mutations done (12 defects, each fails its intended assertion, all reverted); full run 997 passed, box car figures equal baseline but W3.2's last digits
- 2026-12-17 review round 1: braking comment direction fixed, rear_lock_hold rejects a front place, centreline allowance derived
- 2026-12-17 review round 1: per-assertion mutations, P3/P7 measured in debug and release, W3.2 exception and P8 exceptions recorded
- 2026-12-17 round 2: P3 times recorded per test, car_test timed to its end
- 2026-12-17 phase execute → finalize
