// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W5: steering. The wheels reach their angle, the car turns the kinematic bicycle's circle at a gentle
// command, and at the friction limit it slides wide instead of tipping.

namespace steering_tests;

import car;
import frame;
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

let CORNER_SPEED:   f32 = 5.0;
let CORNER_COMMAND: f32 = 0.5;
let LIMIT_SPEED:    f32 = 12.0;

fn run() {
    let r = fixtures::the_4x4();
    turns_at_a_standstill(r);
    turns_the_kinematic_corner(r);
    slides_at_the_limit(r);
}

fn steer(amount: f32) -> car::Controls {
    return car::Controls { steer: amount, throttle: 0.0, brake: 0.0, handbrake: 0.0 };
}

fn turns_at_a_standstill(r: rig::Rig) {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, steer(1.0), 1.0);
    let target, _ = rig::steering_angles(r, 1.0);
    harness::measure("W5.1 inner steering target in degrees", motion::degrees(target));
    let there = motion::at_time(trace, 0.5);
    harness::within("W5.1 inner steering angle after 0.5 s, error in degrees",
                    abs(motion::degrees(there.wheels[rig::FRONT_LEFT].steering_angle - target)), 0.0, 1.0);
    harness::within("W5.1 chassis displacement", length(trace[trace.len - 1].at.p - trace[0].at.p), 0.0, 0.02);
}

// A step that gives the front wheels the left one's angle, as parallel steering does, and is otherwise
// `scenario::step`'s: the air's drag too, so the comparison with Ackermann changes nothing but the angle.
fn step_parallel(s: scenario::Scenario&, controls: car::Controls) {
    physics::apply_force_to_center(s.car.chassis, car::drag(s.car), false);
    var commands = car::plan(s.car, controls, s.config.step);
    let left, _ = rig::steering_angles(s.car.rig, controls.steer);
    commands[rig::FRONT_RIGHT].steer_angle = left;
    for i in rig::CORNERS { wheel::apply(s.car.wheels[i], commands[i]); }
    physics::step(s.world, s.config.step, s.config.sub_steps);
    car::finish(s.car, s.config.step);
    s.tick++;
}

fn corner_curvature(r: rig::Rig, parallel: bool) -> f32 {
    var s = scenario::rolling(r, scenario::Config {}, CORNER_SPEED);
    defer scenario::destroy(s);
    var trace: scenario::Sample[>..] = [];
    for _ in 300 {
        if parallel { step_parallel(s, steer(CORNER_COMMAND)); } else { scenario::step(s, steer(CORNER_COMMAND)); }
        trace.push(scenario::sample(s));
    }
    if !parallel {
        harness::within("W5.2 largest rear wheel steering angle in the corner, degrees", motion::rear_steering_error(trace), 0.0, 0.05);
        harness::within("W5.2 the roll leans outward, in degrees", motion::degrees(motion::mean(trace, 1.5, 4.0, motion::roll_of)), 0.0, 30.0);
    }
    harness::measure(str("W5.2 side-slip in degrees, parallel ", parallel), motion::degrees(motion::mean(trace, 1.5, 4.0, motion::sideslip_of)));
    return motion::path_curvature(trace, 1.5, 4.0);
}

fn turns_the_kinematic_corner(r: rig::Rig) {
    let predicted = theory::curvature(r, theory::tan_steer(r, CORNER_COMMAND));
    harness::measure("W5.2 predicted curvature", predicted);
    harness::near("W5.2 curvature of the Ackermann corner", corner_curvature(r, false), predicted, 0.08);
    harness::measure("W5.2 control: curvature with parallel steering", corner_curvature(r, true));
}

fn slides_at_the_limit(r: rig::Rig) {
    var s = scenario::rolling(r, scenario::Config {}, LIMIT_SPEED);
    defer scenario::destroy(s);
    let g = s.config.gravity;
    let trace = scenario::run_held(s, steer(CORNER_COMMAND), 4.5);
    let grip = theory::tyre(r).friction * g;
    harness::within("W5.3 largest rear wheel steering angle in the slide, degrees", motion::rear_steering_error(trace), 0.0, 0.5);
    // What friction limits is the force across the way the car travels; braking along it must not pass for it.
    let accel = motion::mean_acceleration(trace, 1.0, 2.0);
    harness::measure("W5.3 acceleration along the travel, share of mu g", accel.along / grip);
    harness::measure("W5.3 side-slip over the window, in degrees", motion::degrees(motion::mean(trace, 1.0, 2.0, motion::sideslip_of)));
    harness::measure("W5.3 side-slip at the end, in degrees", motion::degrees(motion::sideslip_of(trace[trace.len - 1])));
    harness::within("W5.3 acceleration across the travel, share of mu g", accel.across / grip, 0.6, 1.1);
    harness::check("W5.3 the car is slowing by less than it turns", abs(accel.along) < accel.across);
    let roll = motion::degrees(motion::mean(trace, 1.0, 2.0, motion::roll_of));
    let predicted = motion::degrees(theory::roll(r, accel.chassis_lateral, g));
    harness::measure("W5.3 roll, share of the quasi-static prediction", roll / predicted);
    harness::within("W5.3 roll in degrees, leaning outward", roll, predicted * 0.6, predicted * 1.6);
    var worst: f32 = 0.0;
    for sample in trace { worst = max(worst, abs(motion::degrees(motion::roll(sample.at)))); }
    harness::within("W5.3 largest roll in degrees", worst, 0.0, 20.0);
    // The design had the car keep its speed within 4 m/s. At 12 m/s and half a command it slides well off
    // its heading, and every tyre's friction then has a part against the way it moves, so the speed goes.
    // The turn's window is therefore the second after the car has settled into it.
    harness::within("W5.3 finding: speed lost in 4.5 s of the limit turn", motion::ground_speed(trace[0]) - motion::ground_speed(trace[trace.len - 1]), 4.0, 11.0);
}
