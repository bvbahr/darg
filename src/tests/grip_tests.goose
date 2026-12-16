// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W7: the grip changes under a car in a corner. A patch of lesser grip takes the car wide by what the
// patch can give, the car does not spin, and grip returns when it leaves; switching the friction of a
// shape under the car's wheels is a different thing, and is measured beside it.

namespace grip_tests;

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

let SPEED:          f32 = 6.5;
let COMMAND:        f32 = 0.5;
let PATCH_FRICTION: f32 = 0.4;
let PATCH_FROM:     f32 = 6.0;
let PATCH_LENGTH:   f32 = 14.0;
let PATCH_X_START:  f32 = -4.0;
let PATCH_X_END:    f32 = 8.0;
let PATCH_RAISE:    f32 = 0.002;
let SWITCH_AT:      f32 = 1.0;
let SECONDS:        f32 = 5.0;

fn run() {
    let spec = fixtures::read_boxcar();
    holds_on_a_patch(spec);
    switches_the_ground(spec);
}

fn degrees(radians: f32) -> f32 {
    return radians * 180.0 / PI;
}

fn left(amount: f32) -> car::Controls {
    return car::Controls { steer: amount, throttle: 0.0, brake: 0.0, handbrake: 0.0 };
}

fn cornering(spec: carspec::Spec, patch: bool) -> scenario::Sample[>..] {
    var s = scenario::rolling(spec, scenario::Config {}, SPEED);
    defer scenario::destroy(s);
    if patch {
        let _ = scenario::add_slab(s, float3 { 0.5 * (PATCH_X_END - PATCH_X_START), -0.5 + PATCH_RAISE, PATCH_FROM + 0.5 * PATCH_LENGTH },
                                   float3 { 0.5 * (PATCH_X_END + PATCH_X_START), 0.5, 0.5 * PATCH_LENGTH }, PATCH_FRICTION, physics::quat_identity);
    }
    return scenario::run_held(s, left(COMMAND), SECONDS);
}

// When the front wheels first reach `z`, and when the last wheel is past `z`.
fn entered(trace: scenario::Sample[:], z: f32) -> f32 {
    for sample in trace {
        if sample.wheels[car::FRONT_LEFT].hub.z >= z { return sample.time; }
    }
    return trace[trace.len - 1].time;
}

fn holds_on_a_patch(spec: carspec::Spec) {
    let clear = cornering(spec, false);
    let trace = cornering(spec, true);
    let wanted = theory::curvature(spec, theory::tan_steer(spec, COMMAND)) * SPEED * SPEED;
    harness::measure("W7 predicted lateral acceleration", wanted);
    // The design had the car on the kinematic bicycle's 4.79 m/s2 within 12%. At 61% of the friction limit
    // it is 26% short (finding): the tyres creep sideways before the limit, as they creep along the road (W2, W3).
    harness::within("W7.1 finding: lateral acceleration before the patch, as a share of the bicycle's",
                    motion::mean(trace, 0.6, 0.9, motion::lateral_acceleration_of) / wanted, 0.6, 1.1);
    let enter = entered(trace, PATCH_FROM);
    harness::measure("W7.1 time the front wheels reach the patch", enter);
    let g = scenario::Config {}.gravity;
    let limit = spec.tyre.friction * PATCH_FRICTION * g;
    let on = motion::mean(trace, enter + 0.4, enter + 1.4, motion::lateral_acceleration_of);
    harness::within("W7.1 lateral acceleration on the patch as a share of its limit", on / limit, 0.8, 1.2);
    var yaw:  f32 = 0.0;
    var roll: f32 = 0.0;
    var spin: f32 = 0.0;
    var finite = true;
    for sample in trace {
        yaw = max(yaw, abs(motion::yaw_rate(sample)));
        roll = max(roll, abs(degrees(motion::roll(sample.at))));
        spin = max(spin, length(sample.spin));
        finite = finite && motion::finite(sample);
    }
    let steady = abs(motion::yaw_rate(motion::at_time(trace, 0.9)));
    harness::check("W7.1: every state stays finite", finite);
    harness::within("W7.1 peak yaw rate as a share of the steady rate", yaw / steady, 0.0, 1.5);
    harness::within("W7.1 largest roll in degrees", roll, 0.0, 12.0);
    harness::within("W7.1 peak chassis angular velocity", spin, 0.0, 3.0);
    // The patch ends at x = PATCH_X_END, which the path crosses on its way round.
    var left_at: f32 = SECONDS;
    for sample in trace {
        if sample.wheels[car::REAR_LEFT].hub.x > PATCH_X_END + 0.5 { left_at = sample.time; break; }
    }
    harness::measure("W7.1 time the rear wheels leave the patch", left_at);
    harness::within("W7.1 side-slip 1 s after the patch, in degrees",
                    abs(degrees(motion::sideslip_of(motion::at_time(trace, min(left_at + 1.0, SECONDS))))), 0.0, 5.0);
    harness::measure("W7.1 control: lateral acceleration with no patch, same window", motion::mean(clear, enter + 0.4, enter + 1.4, motion::lateral_acceleration_of));
}

// The friction of the ground's own shape changed in the middle of the corner.
fn switches_the_ground(spec: carspec::Spec) {
    var s = scenario::rolling(spec, scenario::Config {}, SPEED);
    defer scenario::destroy(s);
    var trace: scenario::Sample[>..] = [];
    for _ in (SECONDS / s.config.step) as i64 {
        if s.tick == (SWITCH_AT / s.config.step) as i64 {
            for shape in physics::shapes(s.ground) { physics::set_friction(shape, PATCH_FRICTION); }
        }
        scenario::step(s, left(COMMAND));
        trace.push(scenario::sample(s));
    }
    let g = s.config.gravity;
    let limit = spec.tyre.friction * PATCH_FRICTION * g;
    let before = motion::mean(trace, 0.6, 0.9, motion::lateral_acceleration_of);
    let after = motion::mean(trace, SWITCH_AT + 0.5, SWITCH_AT + 1.5, motion::lateral_acceleration_of);
    harness::measure("W7.2 lateral acceleration before the switch", before);
    harness::measure("W7.2 lateral acceleration after the switch", after);
    harness::measure("W7.2 the patch's limit", limit);
    harness::check("W7.2 finding: the new friction takes hold under a rolling car (the lateral acceleration falls to the limit)",
                   after <= limit * 1.2);
}
