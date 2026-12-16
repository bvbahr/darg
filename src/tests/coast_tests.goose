// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// G1, coast, in the provisional form PLAN step 2 gives it: the car rolls at 100 km/h on dry asphalt with the
// throttle shut. The gearbox state and engine braking do not exist yet, so the runs seed no gear and set no
// inhibit (today's car picks its gear every step, and at throttle 0 with no engine braking the gear transmits
// nothing), and the contributions isolated are rolling resistance and the air's drag. Step 5 reruns G1 in
// full. The drag-limited top speed is held here too, against `theory`'s derived gear and speed.

namespace coast_tests;

import car;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import vec;

let GRAVITY:    f32 = 9.81;
let ROAD_SPEED: f32 = 100.0 / 3.6;
// The car settles this long after its start before anything is measured (G1).
let SETTLE: f32 = 0.5;
// Each contribution is within this share of its own prediction (G1).
let CONTRIBUTION_SHARE: f32 = 0.1;
// The deceleration is averaged from SETTLE to here, and the speed lost is counted over LOSS_SECONDS from SETTLE.
let WINDOW_END:   f32 = 1.0;
let LOSS_SECONDS: f32 = 5.0;
// The top speed is run from this speed on a ground long enough for the car to reach it, for this long, and is
// within the share TOP_SPEED_SHARE of the one theory derives (PLAN step 2).
let TOP_SPEED_START:   f32 = 150.0 / 3.6;
let TOP_SPEED_SECONDS: f32 = 70.0;
let TOP_SPEED_GROUND:  f32 = 8000.0;
let TOP_SPEED_SHARE:   f32 = 0.05;
// The margin skelly's bench gives a manual box (spikeWorld.ts:69–80), which the gear rule's prediction uses
// until PLAN step 5 reads it from the vehicle tuning.
let BENCH_SHIFT_MARGIN: f32 = 0.05;

fn run() {
    let r = fixtures::the_4x4();
    has_skellys_air(r);
    coasts(r);
    drags_in_the_air(r);
    reaches_its_top_speed(r);
}

// The rig's air is skelly's: density 1.2 and drag coefficient 0.45 from the vehicle tuning, over the 3.91 m2 of
// the fittings' boxes.
fn has_skellys_air(r: rig::Rig) {
    harness::near("G1: the rig's air density, kg/m3", r.air.density, 1.2, 0.0001);
    harness::near("G1: the rig's drag coefficient", r.air.coefficient, 0.45, 0.0001);
    harness::near("G1: the rig's frontal area, m2", r.air.area, 3.91, 0.005);
    let boxes = fixtures::fitting_boxes();
    harness::near("G1: the rig's frontal area is the span of the fittings' boxes, m2", r.air.area, theory::frontal_area(boxes), 0.0001);
}

// What a coast measured: the mean deceleration from SETTLE to WINDOW_END, and the speed lost over LOSS_SECONDS
// from SETTLE, and the planar speed at the middle of the window and at SETTLE, which the predictions start from.
struct Coast { deceleration: f32, lost: f32, window_speed: f32, start_speed: f32 }

fn coast(r: rig::Rig) -> Coast {
    var s = scenario::rolling(r, scenario::uniform(scenario::the_games(), "asphalt_dry"), ROAD_SPEED);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, SETTLE + LOSS_SECONDS);
    let from = motion::at_time(trace, SETTLE);
    let to = motion::at_time(trace, WINDOW_END);
    let end = motion::at_time(trace, SETTLE + LOSS_SECONDS);
    return Coast {
        deceleration: (motion::ground_speed(from) - motion::ground_speed(to)) / (to.time - from.time),
        lost:         motion::ground_speed(from) - motion::ground_speed(end),
        window_speed: 0.5 * (motion::ground_speed(from) + motion::ground_speed(to)),
        start_speed:  motion::ground_speed(from),
    };
}

// Rolling resistance alone, then the air's drag as the difference of the run with it from the run without,
// each within CONTRIBUTION_SHARE of the prediction of its own, over the mass a push along the road feels.
fn coasts(r: rig::Rig) {
    let still = coast(scenario::without_air(r));
    let windy = coast(r);
    let m = theory::effective_mass(r);
    let rolling_predicted = theory::coast_deceleration(r, GRAVITY, theory::NO_AIR, still.window_speed, 0.0);
    harness::measure("G1: rolling alone, predicted deceleration, m/s2", rolling_predicted);
    harness::near("G1: rolling alone, deceleration over 0.5 to 1.0 s, m/s2", still.deceleration, rolling_predicted, CONTRIBUTION_SHARE);
    let rolling_lost = theory::coast_speed_lost(r, GRAVITY, theory::NO_AIR, still.start_speed, LOSS_SECONDS);
    harness::near("G1: rolling alone, speed lost over 5 s, m/s", still.lost, rolling_lost, CONTRIBUTION_SHARE);
    let drag_predicted = theory::drag_force(r.air, windy.window_speed) / m;
    harness::measure("G1: drag, predicted deceleration, m/s2", drag_predicted);
    harness::near("G1: drag, deceleration over 0.5 to 1.0 s less rolling alone's, m/s2", windy.deceleration - still.deceleration,
                  drag_predicted, CONTRIBUTION_SHARE);
    let both_lost = theory::coast_speed_lost(r, GRAVITY, r.air, windy.start_speed, LOSS_SECONDS);
    let drag_lost = both_lost - theory::coast_speed_lost(r, GRAVITY, theory::NO_AIR, windy.start_speed, LOSS_SECONDS);
    harness::near("G1: drag, speed lost over 5 s less rolling alone's, m/s", windy.lost - still.lost, drag_lost, CONTRIBUTION_SHARE);
}

// The air's pull is against the whole velocity, vertical too, and holds with no wheel on the ground. A car
// thrown through zero gravity at (30, 10, 40) m/s loses speed as v = v0 / (1 + k v0 t / m) says of a force of
// k v2 on the car's whole mass, and its direction does not turn.
fn drags_in_the_air(r: rig::Rig) {
    var config = scenario::Config { gravity: 0.0 };
    config.step = 1.0 / 240.0;
    config.sub_steps = 8;
    var s = scenario::create(r, config, float3_0, 0.0);
    defer scenario::destroy(s);
    scenario::lift(s, 30.0);
    let v0 = float3 { 30.0, 10.0, 40.0 };
    car::set_velocity(s.car, v0);
    let seconds: f32 = 1.0;
    for _ in (seconds / config.step + 0.5) as i64 { scenario::step(s, car::COASTING); }
    var momentum = physics::linear_velocity(s.car.chassis) * r.chassis.mass;
    for w, i in s.car.wheels { momentum += physics::linear_velocity(w.body) * r.corners[i].tyre.mass; }
    let v = momentum / rig::total_mass(r);
    let k = 0.5 * r.air.density * r.air.coefficient * r.air.area;
    let predicted = length(v0) / (1.0 + k * length(v0) * seconds / rig::total_mass(r));
    harness::measure("G1: in the air, the speed lost in 1 s from 51 m/s, m/s", length(v0) - length(v));
    harness::near("G1: in the air, the speed after 1 s is the drag's, m/s", length(v), predicted, 0.002);
    harness::near("G1: in the air, the drag leaves the direction alone, x over z", v.x / v.z, v0.x / v0.z, 0.002);
    harness::near("G1: in the air, the drag leaves the direction alone, y over z", v.y / v.z, v0.y / v0.z, 0.002);
}

// Full throttle on a long ground, from a speed in 3rd and 4th, ends in the gear and near the speed theory derives
// for drag against the pull: 4th, about 186 km/h, with 5th pulling less there (DESIGN, Risks).
fn reaches_its_top_speed(r: rig::Rig) {
    let dry = theory::tyre(r).friction * fixtures::material_friction("asphalt_dry");
    let top = theory::top_speed(r, GRAVITY, r.air, dry, BENCH_SHIFT_MARGIN);
    harness::measure("G1: theory's drag-limited top speed, km/h", top.speed * 3.6);
    harness::check("G1: theory holds the top speed in 4th", top.gear == 3);
    var config = scenario::uniform(scenario::the_games(), "asphalt_dry");
    config.ground_length = TOP_SPEED_GROUND;
    var s = scenario::rolling(r, config, TOP_SPEED_START);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 }, TOP_SPEED_SECONDS);
    let end = trace[trace.len - 1];
    harness::measure("G1: the car's speed at the end, km/h", motion::ground_speed(end) * 3.6);
    harness::near("G1: the car's top speed is theory's", motion::ground_speed(end), top.speed, TOP_SPEED_SHARE);
    harness::check("G1: the car holds theory's top gear", end.gear == top.gear);
    harness::measure("G1: the car's end position, x", end.at.p.x);
    harness::measure("G1: the car's end position, z", end.at.p.z);
    harness::check("G1: it is still on the ground it was given", scenario::on_ground(config, end.at.p, 50.0));
}
