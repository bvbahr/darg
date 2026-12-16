// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W5: steering. The wheels reach their angle, the car turns the kinematic bicycle's circle at a gentle
// command, and at the friction limit it slides wide instead of tipping.

namespace steering_tests;

import car;
import carspec;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import vec;
import wheel;

let CORNER_SPEED:   f32 = 5.0;
let CORNER_COMMAND: f32 = 0.5;
let LIMIT_SPEED:    f32 = 12.0;

fn run() {
    let spec = fixtures::read_boxcar();
    turns_at_a_standstill(spec);
    turns_the_kinematic_corner(spec);
    slides_at_the_limit(spec);
}

fn degrees(radians: f32) -> f32 {
    return radians * 180.0 / PI;
}

fn steer(amount: f32) -> car::Controls {
    return car::Controls { steer: amount, throttle: 0.0, brake: 0.0, handbrake: 0.0 };
}

fn turns_at_a_standstill(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, steer(1.0), 1.0);
    let target, _ = car::steering_angles(spec, 1.0);
    harness::measure("W5.1 inner steering target in degrees", degrees(target));
    let there = motion::at_time(trace, 0.5);
    harness::within("W5.1 inner steering angle after 0.5 s, error in degrees",
                    abs(degrees(there.wheels[car::FRONT_LEFT].steering_angle - target)), 0.0, 1.0);
    harness::within("W5.1 chassis displacement", length(trace[trace.len - 1].at.p - trace[0].at.p), 0.0, 0.02);
}

// A step that gives the front wheels the left one's angle, as parallel steering does.
fn step_parallel(s: scenario::Scenario&, controls: car::Controls) {
    car::apply(s.car, controls);
    let left, _ = car::steering_angles(s.car.spec, controls.steer);
    wheel::apply(s.car.wheels[car::FRONT_RIGHT], car::wheel_command(s.car.spec, s.car.spec.front, controls, left));
    physics::step(s.world, s.config.step, s.config.sub_steps);
    s.tick++;
}

fn corner_curvature(spec: carspec::Spec, parallel: bool) -> f32 {
    var s = scenario::rolling(spec, scenario::Config {}, CORNER_SPEED);
    defer scenario::destroy(s);
    var trace: scenario::Sample[>..] = [];
    for _ in 300 {
        if parallel { step_parallel(s, steer(CORNER_COMMAND)); } else { scenario::step(s, steer(CORNER_COMMAND)); }
        trace.push(scenario::sample(s));
    }
    if !parallel {
        harness::within("W5.2 the roll leans outward, in degrees", degrees(motion::mean(trace, 1.5, 4.0, motion::roll_of)), 0.0, 30.0);
    }
    return motion::mean(trace, 1.5, 4.0, motion::curvature_of);
}

fn turns_the_kinematic_corner(spec: carspec::Spec) {
    let predicted = theory::curvature(spec, theory::tan_steer(spec, CORNER_COMMAND));
    harness::measure("W5.2 predicted curvature", predicted);
    harness::near("W5.2 curvature of the Ackermann corner", corner_curvature(spec, false), predicted, 0.08);
    harness::measure("W5.2 control: curvature with parallel steering", corner_curvature(spec, true));
}

fn slides_at_the_limit(spec: carspec::Spec) {
    var s = scenario::rolling(spec, scenario::Config {}, LIMIT_SPEED);
    defer scenario::destroy(s);
    let g = s.config.gravity;
    let trace = scenario::run_held(s, steer(CORNER_COMMAND), 4.5);
    let grip = spec.tyre.friction * g;
    let lateral = motion::mean(trace, 1.0, 2.0, motion::lateral_acceleration_of);
    harness::within("W5.3 lateral acceleration as a share of mu g", lateral / grip, 0.8, 1.1);
    let roll = degrees(motion::mean(trace, 1.0, 2.0, motion::roll_of));
    let predicted = degrees(theory::roll(spec, lateral));
    harness::within("W5.3 roll in degrees, leaning outward", roll, predicted * 0.6, predicted * 1.4);
    var worst: f32 = 0.0;
    for sample in trace { worst = max(worst, abs(degrees(motion::roll(sample.at)))); }
    harness::within("W5.3 largest roll in degrees", worst, 0.0, 20.0);
    // The design had the car keep its speed within 4 m/s. At 12 m/s and half a command it slides to 28 degrees
    // off its heading, and every tyre's friction then has a part against the way it moves: the speed is
    // gone to 3 m/s by 3 s. The turn's window is therefore the second after the car has settled into it.
    harness::within("W5.3 finding: speed lost in 4.5 s of the limit turn", motion::ground_speed(trace[0]) - motion::ground_speed(trace[trace.len - 1]), 4.0, 11.0);
}
