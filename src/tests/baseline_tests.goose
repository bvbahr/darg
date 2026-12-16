// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// S5a's baselines: today's 4x4 failing as the owner's first drive found it, reproduced at the game's step
// on dry asphalt, so the slice's design rests on tests and not on a removed probe. Each S5a step that fixes
// one turns its reproduction into the gate that replaces it (the unit's PLAN.md).

namespace baseline_tests;

import car;
import frame;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;

let DRY_ASPHALT: f32 = 0.9; // content/course/surfaces.json, asphalt_dry
let ROAD_SPEED:  f32 = 100.0 / 3.6;
let FULL_PEDAL = car::Controls { throttle: 0.0, brake: 1.0, handbrake: 0.0, steer: 0.0 };
let HANDBRAKE = car::Controls { throttle: 0.0, brake: 0.0, handbrake: 1.0, steer: 0.0 };
let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };

fn run() {
    let r = fixtures::the_4x4();
    drops_to_first_with_locked_wheels(r);
    spins_in_a_full_stop(r);
    drifts_under_full_throttle(r);
    coasts_on_rolling_resistance_alone(r);
    scrubs_the_front_on_a_held_key(r);
}

fn dry() -> scenario::Config {
    var c = scenario::the_games();
    c.ground_friction = DRY_ASPHALT;
    return c;
}

// The gearbox takes its gear from the driven wheels' spin, so wheels slowed by the brakes put it in first
// at road speed: the owner's "80 km/h in 1st", one way to see it.
fn drops_to_first_with_locked_wheels(r: rig::Rig) {
    harness::within("S5a baseline: road speed when first is first shown in a full-pedal stop from 100 km/h, km/h",
                    first_gear_speed(r, FULL_PEDAL) * 3.6, 80.0, 95.0);
    harness::within("S5a baseline: road speed when first is first shown under the handbrake from 100 km/h, km/h",
                    first_gear_speed(r, HANDBRAKE) * 3.6, 90.0, 99.5);
}

fn first_gear_speed(r: rig::Rig, c: car::Controls) -> f32 {
    var s = scenario::rolling(r, dry(), ROAD_SPEED);
    defer scenario::destroy(s);
    // A new car's gear is first until its first step chooses one (car.goose's create), so count from a
    // gear above first.
    var above = false;
    for sample in scenario::run_held(s, c, 2.0) {
        if sample.gear > 0 { above = true; }
        if above && sample.gear == 0 { return motion::ground_speed(sample); }
    }
    return 0.0;
}

// Skelly's 900/850 N m locks the rear first in a full stop from 100 km/h and the car spins; it spins with
// its centre of mass on the midline too, so the off-centre centre is not the cause.
fn spins_in_a_full_stop(r: rig::Rig) {
    harness::within("S5a baseline: largest heading change in a full-pedal stop from 100 km/h, degrees", worst_heading(r), 90.0, 180.0);
    var centre = r.chassis.center;
    centre.x = 0.0;
    harness::within("S5a baseline: the same with the centre of mass on the midline, degrees",
                    worst_heading(fixtures::the_4x4_with_centre(centre)), 90.0, 180.0);
}

fn worst_heading(r: rig::Rig) -> f32 {
    var s = scenario::rolling(r, dry(), ROAD_SPEED);
    defer scenario::destroy(s);
    var worst: f32 = 0.0;
    for sample in scenario::run_held(s, FULL_PEDAL, 6.0) { worst = max(worst, abs(motion::degrees(motion::heading(sample.at)))); }
    return worst;
}

// The production drivetrain at full throttle drifts right while its tyres spin; W2.1's constant drive,
// with no gears and no wheelspin, drifts far less; at part throttle the drift is gone.
fn drifts_under_full_throttle(r: rig::Rig) {
    let full = drive_end(r, FULL_THROTTLE);
    harness::within("S5a baseline: heading after 9 s at full throttle, left positive, degrees", motion::degrees(motion::heading(full.at)), -1.2, -0.75);
    harness::within("S5a baseline: sideways after 9 s at full throttle, left positive, m", full.at.p.x, -2.7, -1.8);
    let constant = drive_end(scenario::constant_drive(r, 490.0), FULL_THROTTLE);
    harness::within("S5a baseline: heading after 9 s of W2.1's constant drive, degrees", motion::degrees(motion::heading(constant.at)), -0.3, -0.15);
    let part = drive_end(r, car::Controls { throttle: 0.3, brake: 0.0, handbrake: 0.0, steer: 0.0 });
    harness::within("S5a baseline: heading after 9 s at throttle 0.3, degrees", abs(motion::degrees(motion::heading(part.at))), 0.0, 0.1);
}

fn drive_end(r: rig::Rig, c: car::Controls) -> scenario::Sample {
    var s = scenario::at_rest(r, dry());
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, c, 9.0);
    return trace[trace.len - 1];
}

// Coasting from 100 km/h loses only rolling resistance: no air drag, no engine braking.
fn coasts_on_rolling_resistance_alone(r: rig::Rig) {
    var s = scenario::rolling(r, dry(), ROAD_SPEED);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 1.5);
    let from = motion::at_time(trace, 0.5);
    let to = motion::at_time(trace, 1.5);
    let deceleration = (motion::ground_speed(from) - motion::ground_speed(to)) / (to.time - from.time);
    harness::within("S5a baseline: coasting deceleration at 100 km/h, m/s2", deceleration, 0.12, 0.17);
}

// A held key at 72 km/h asks for half the lock, a 9.3 m turn; the car turns as wide as its grip allows,
// the front tyres scrubbing far past the slip at which their force stops rising.
fn scrubs_the_front_on_a_held_key(r: rig::Rig) {
    let speed: f32 = 20.0;
    var s = scenario::rolling(r, dry(), speed);
    defer scenario::destroy(s);
    var last = scenario::sample(s);
    for _ in (3.0 / s.config.step) as i64 {
        let err = speed - motion::speed(last);
        scenario::step(s, car::Controls { throttle: clamp(0.6 * err, 0.0, 1.0), brake: 0.0, handbrake: 0.0, steer: 0.5 });
        last = scenario::sample(s);
    }
    let front = 0.5 * (slip(s, rig::FRONT_LEFT) + slip(s, rig::FRONT_RIGHT));
    harness::within("S5a baseline: front slip angle on a held key at 72 km/h, degrees", abs(motion::degrees(front)), 10.0, 20.0);
    let radius = motion::ground_speed(last) / abs(motion::yaw_rate(last));
    harness::within("S5a baseline: turn radius on a held key at 72 km/h, m", radius, 55.0, 70.0);
}

// A wheel's slip angle: its velocity's angle from where it rolls, about the chassis's up.
fn slip(s: scenario::Scenario, i: i64) -> f32 {
    let axle = physics::rotate(physics::transform(s.car.wheels[i].body).q, frame::LEFT);
    let up = physics::rotate(physics::transform(s.car.chassis).q, frame::UP);
    let rolls = normalize(cross(axle, up));
    let v = physics::linear_velocity(s.car.wheels[i].body);
    return atan2(dot(v, axle), dot(v, rolls));
}
