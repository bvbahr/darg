// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W2: full throttle on flat ground. The motors' torque is the car's acceleration; past what grip can
// give the car gets grip's limit and no more; and a wheel left to the solver's default spin clamp caps
// the car's speed.

namespace drive_tests;

import car;
import carspec;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import wheel;

let FULL_THROTTLE = car::Controls { throttle: 1.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };
let RUN_SECONDS:      f32 = 9.0;
let TRACTION_SECONDS: f32 = 2.0;
let SPIN_SECONDS:     f32 = 6.0;
// A torque above what any wheel's grip can pass to the road, to see what grip gives alone.
let TRACTION_TORQUE: f32 = 2760.0;

fn run() {
    let spec = fixtures::read_boxcar();
    accelerates(spec);
    spins_with_the_road(spec);
    stops_at_the_spin_clamp(spec);
    is_limited_by_grip(spec);
}

fn accelerates(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    let a = theory::drive_acceleration(spec, spec.drive.torque_per_wheel);
    harness::measure("W2 predicted acceleration", a);
    var worst: f32 = 0.0;
    for sample in trace {
        if sample.time >= 2.0 {
            worst = max(worst, abs(motion::speed(sample) - a * sample.time) / (a * sample.time));
        }
    }
    harness::within("W2.1 largest speed error against a t, as a share of a t", worst, 0.0, 0.08);
    let last = trace[trace.len - 1];
    harness::within("W2.1 speed at the end passes the spin clamp's", motion::speed(last), spin_clamp(spec, s.config), 100.0);
    harness::within("W2.1 heading drift in degrees", abs(motion::heading(last.at)) * 180.0 / PI, 0.0, 0.5);
    harness::within("W2.1 lateral drift", abs(last.at.p.x), 0.0, 1.0);
    harness::within("W2.1 largest rear wheel steering angle under full throttle, degrees", motion::rear_steering_error(trace), 0.0, 0.05);
    let squat = theory::squat(spec, a, s.config.gravity) * 180.0 / PI;
    let pitch = motion::mean(trace, 3.0, RUN_SECONDS, motion::pitch_of) * 180.0 / PI;
    harness::within("W2.1 steady pitch in degrees against the springs' squat", pitch, squat - 0.25, squat + 0.25);
}

// A wheel's spin runs ahead of the road by an amount that follows the size of its turn per step: at the
// 60 Hz step and 50 rad/s a wheel gets 9% ahead of the speed it rolls at, though the car still gains
// speed as the torque says. At a quarter of the step the lead is within the bound the design asked for.
fn spins_with_the_road(spec: carspec::Spec) {
    let slow = spin_lead(spec, scenario::Config {});
    let fine = spin_lead(spec, scenario::Config { step: 1.0 / 240.0 });
    harness::within("W2.1 finding: wheel spin ahead of the road at 60 Hz", slow, 0.0, 0.15);
    harness::within("W2.1 wheel spin ahead of the road at 240 Hz", fine, 0.0, 0.03);
}

fn spin_lead(spec: carspec::Spec, config: scenario::Config) -> f32 {
    var s = scenario::at_rest(spec, config);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, SPIN_SECONDS);
    let last = trace[trace.len - 1];
    var worst: f32 = 0.0;
    for w in last.wheels {
        worst = max(worst, abs(w.spin_speed * spec.tyre.radius / motion::speed(last) - 1.0));
    }
    return worst;
}

fn spin_clamp(spec: carspec::Spec, config: scenario::Config) -> f32 {
    return 0.25 * PI * spec.tyre.radius / config.step;
}

fn stops_at_the_spin_clamp(spec: carspec::Spec) {
    var s = scenario::at_rest(spec, scenario::Config {});
    defer scenario::destroy(s);
    for w in s.car.wheels { physics::allow_fast_rotation(w.body, false); }
    let trace = scenario::run_held(s, FULL_THROTTLE, RUN_SECONDS);
    let cap = spin_clamp(spec, s.config);
    let last = trace[trace.len - 1];
    harness::measure("W2.2 predicted clamp speed without allow_fast_rotation", cap);
    harness::within("W2.2 speed at the end without allow_fast_rotation", motion::speed(last), 0.0, cap * 1.05);
}

fn is_limited_by_grip(spec: carspec::Spec) {
    var strong = spec;
    strong.drive.torque_per_wheel = TRACTION_TORQUE;
    var s = scenario::at_rest(strong, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, FULL_THROTTLE, TRACTION_SECONDS);
    let last = trace[trace.len - 1];
    let grip = theory::grip_acceleration(spec, s.config.gravity);
    let a = (motion::speed(last) - motion::speed(motion::at_time(trace, 0.5))) / (last.time - 0.5);
    harness::measure("W2.3 predicted grip acceleration", grip);
    harness::within("W2.3 acceleration as a share of grip's", a / grip, 0.9, 1.02);
    harness::within("W2.3 pitch in degrees", abs(motion::pitch(last.at)) * 180.0 / PI, 0.0, 6.0);
}
