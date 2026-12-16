// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W12: the tilt table. The ground is banked in steps until the car goes over. With the tyre unable to
// slide, the angle is the mass's, the centre's and the track's, with no tyre model in it.

namespace tilt_tests;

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

let STEP_DEGREES: i64 = 5;
let TOP_DEGREES:  i64 = 55;
let STABLE_AT:    i64 = 30;
let SETTLE:       f32 = 1.0;
let SECONDS:      f32 = 3.0;
// Past this the car's up has left the ground's normal for good: it is over.
let OVER: f32 = 60.0;
// A ground this grippy cannot slide the tyres: the mixed friction is the tyre's times the ground's.
let GRIP: f32 = 10.0;

fn run() {
    let spec = fixtures::read_boxcar();
    var first_over: i64 = 0;
    for step in TOP_DEGREES / STEP_DEGREES + 1 {
        let degrees = step * STEP_DEGREES;
        let tilted, drift = bank(spec, degrees);
        if tilted > OVER && first_over == 0 { first_over = degrees; }
        if degrees == STABLE_AT {
            harness::check(str("W12 stable at ", degrees, " degrees"), tilted < OVER);
            harness::within(str("W12 drift at ", degrees, " degrees"), drift, 0.0, 0.05);
        }
    }
    let theory = theory::tipping_bank(spec) * 180.0 / PI;
    harness::measure("W12 static tipping angle in degrees", theory);
    harness::within("W12 the car tips over by 55 degrees, first angle over in degrees", first_over as f32, 1.0, TOP_DEGREES as f32);
    harness::within("W12 first angle over, as a share of the static angle", first_over / theory, 0.8, 1.0);
}

// The car's lean away from the ground's normal at the end, and how far it moved over the last seconds.
fn bank(spec: carspec::Spec, degrees: f32) -> f32, f32 {
    let config = scenario::Config { bank: degrees * PI / 180.0, ground_friction: GRIP };
    var s = scenario::at_rest(spec, config);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::Controls { handbrake: 1.0, .. }, SECONDS);
    harness::check(str("W12 bank ", degrees, " degrees: every state stays finite"), motion::all_finite(trace));
    let last = trace[trace.len - 1];
    let normal = physics::rotate(scenario::ground_frame(config), frame::UP);
    let up = physics::rotate(last.at.q, frame::UP);
    let lean = acos(min(1.0, max(-1.0, dot(up, normal)))) * 180.0 / PI;
    let drift = length(last.at.p - motion::at_time(trace, SETTLE).at.p);
    harness::measure(str("W12 bank ", degrees, " degrees: lean in degrees"), lean);
    harness::measure(str("W12 bank ", degrees, " degrees: drift"), drift);
    return lean, drift;
}
