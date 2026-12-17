// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W10: the wheel's shape and its rolling resistance. A sphere rolls without noise, a hull grips a flat
// patch; this measures what each costs at the export's wheel width, and whether the material's
// rolling_resistance is a usable drag.

namespace wheel_shape_tests;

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
import wheel;

let COAST_SPEED:   f32    = 15.0;
let COAST_SECONDS: f32    = 10.0;
let SHAPES:        i64[3] = [0, 32, 16];

fn run() {
    let r = fixtures::the_4x4();
    harness::measure("W10 tyre width the hulls are built at, the export's", theory::tyre(r).width);
    for i in 3 {
        rolls_free(r, SHAPES[i]);
        steers_at_a_standstill(r, SHAPES[i]);
    }
    drags_by_rolling_resistance(r);
}

// The tyre's shape and rolling resistance on a car with no air: what is measured is the wheel's own drag.
fn shaped(r: rig::Rig, sides: i64, resistance: f32) -> rig::Rig {
    var out = scenario::without_air(r);
    for i in rig::CORNERS {
        out.corners[i].tyre.sides = sides;
        out.corners[i].tyre.rolling_resistance = resistance;
    }
    return out;
}

fn label(sides: i64) -> u8[] {
    return if sides == 0 { str("sphere") } else { str(sides, "-gon") };
}

fn coast(r: rig::Rig) -> scenario::Sample[>..] {
    var s = scenario::rolling(scenario::without_engine_braking(r), scenario::Config {}, COAST_SPEED);
    defer scenario::destroy(s);
    return scenario::run_held(s, car::COASTING, COAST_SECONDS);
}

fn rolls_free(r: rig::Rig, sides: i64) {
    let name = str("W10.1 ", label(sides), " coasting at ", COAST_SPEED, " m/s for ", COAST_SECONDS, " s: ");
    let trace = coast(shaped(r, sides, 0.0));
    let step = scenario::Config {}.step;
    var sum:   f32 = 0.0;
    var count: f32 = 0.0;
    // From the second second: the car first settles from its placement.
    for i in trace.len - 1 {
        guard trace[i].time >= 1.0 else { continue; }
        let up = (trace[i + 1].velocity.y - trace[i].velocity.y) / step;
        sum += up * up;
        count += 1.0;
    }
    let last = trace[trace.len - 1];
    let lost = 1.0 - motion::ground_speed(last) / COAST_SPEED;
    harness::measure(str(name, "speed lost over the ground, share"), lost);
    harness::measure(str(name, "heading turned in degrees"), motion::heading(last.at) * 180.0 / PI);
    harness::measure(str(name, "vertical acceleration RMS"), sqrt(sum / count));
    // The hulls are measured only: they lose most of the speed (the design's bound was 3%).
    if sides == 0 {
        harness::within(str(name, "speed lost over the ground, share"), lost, 0.0, 0.03);
        harness::within(str(name, "heading turned in degrees"), abs(motion::heading(last.at)) * 180.0 / PI, 0.0, 0.5);
        harness::within(str(name, "vertical acceleration RMS"), sqrt(sum / count), 0.0, 0.5);
    }
}

fn steers_at_a_standstill(r: rig::Rig, sides: i64) {
    let shape = shaped(r, sides, 0.0);
    var s = scenario::at_rest(shape, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::Controls { steer: 1.0, throttle: 0.0, brake: 0.0, handbrake: 0.0 }, 1.0);
    let target, _ = rig::steering_angles(shape, 1.0);
    let there = motion::at_time(trace, 0.5);
    let error = abs(there.wheels[rig::FRONT_LEFT].steering_angle - target) * 180.0 / PI;
    harness::measure(str("W10.2 ", label(sides), " at a standstill, steering error in degrees"), error);
    if sides == 0 {
        harness::within("W10.2 sphere at a standstill, steering error in degrees", error, 0.0, 1.0);
    }
}

// skelly's rolling resistance, a share of the weight, so a deceleration of that share of g.
fn drags_by_rolling_resistance(r: rig::Rig) {
    let resistance = theory::tyre(r).rolling_resistance;
    let gravity = scenario::Config {}.gravity;
    let trace = coast(shaped(r, 0, resistance));
    let decel = (COAST_SPEED - motion::ground_speed(trace[trace.len - 1])) / COAST_SECONDS;
    harness::measure(str("W10.3 sphere with rolling resistance ", resistance, ": deceleration"), decel);
    harness::within(str("W10.3 sphere with rolling resistance ", resistance, ": share of the predicted g times it"),
                    decel / (resistance * gravity), 0.7, 1.3);
    let hull = coast(shaped(r, 32, resistance));
    harness::measure(str("W10.3 32-gon with rolling resistance ", resistance, ": deceleration"),
                     (COAST_SPEED - motion::ground_speed(hull[hull.len - 1])) / COAST_SECONDS);
}
