// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W3: braking from a roll. Locked wheels slide at the tyre's friction; the pedal's torque, short of it,
// slows the car as its torque says; the handbrake locks the rear alone; and a patch of lesser grip takes
// the friction the mixing rule makes of it.

namespace brake_tests;

import car;
import carspec;
import frame;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import vec;
import wheel;

let ROLL_SPEED:  f32 = 15.0;
let PATCH_SPEED: f32 = 10.0;
let FULL_BRAKE = car::Controls { brake: 1.0, throttle: 0.0, handbrake: 0.0, steer: 0.0 };
let HANDBRAKE = car::Controls { handbrake: 1.0, throttle: 0.0, brake: 0.0, steer: 0.0 };
// A brake torque above what any tyre's grip holds: every wheel locks.
let LOCKING_TORQUE: f32 = 3000.0;
let PATCH_FRICTION: f32 = 0.4;
let PATCH_START:    f32 = -2.0;
let PATCH_LENGTH:   f32 = 6.0;
// The patch stands this far above the ground, so that a wheel is on one or the other and never both.
let PATCH_RAISE: f32 = 0.002;

fn run() {
    let spec = fixtures::read_boxcar();
    locks_and_slides(spec);
    brakes_by_the_pedal(spec);
    brakes_by_the_handbrake(spec);
    brakes_on_a_patch(spec);
}

fn degrees(radians: f32) -> f32 {
    return radians * 180.0 / PI;
}

fn locks_and_slides(spec: carspec::Spec) {
    var locking = spec;
    locking.front.pedal_brake_torque = LOCKING_TORQUE;
    locking.rear.pedal_brake_torque = LOCKING_TORQUE;
    var s = scenario::rolling(locking, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let g = s.config.gravity;
    let a = theory::grip_acceleration(spec, g);
    let trace = scenario::run_held(s, FULL_BRAKE, 2.2);
    let start = trace[0];
    // The distance to a stop, from where the car stops: the first sample at which it has.
    var stopped = trace[trace.len - 1];
    for sample in trace {
        if motion::speed(sample) < 0.05 { stopped = sample; break; }
    }
    let distance = length(stopped.at.p - start.at.p);
    harness::within("W3.1 stopping distance as a share of v^2 / 2 mu g",
                    distance / (ROLL_SPEED * ROLL_SPEED / (2.0 * a)), 0.9, 1.1);
    harness::within("W3.1 heading change in degrees", abs(degrees(motion::heading(stopped.at))), 0.0, 2.0);
    harness::within("W3.1 lateral displacement", abs(stopped.at.p.x), 0.0, 0.15);
    let dive = -degrees(theory::squat(spec, a, g));
    let pitch = degrees(motion::mean(trace, 0.3, 1.2, motion::pitch_of));
    harness::within("W3.1 dive pitch in degrees", pitch, dive * 1.5, dive * 0.5);
    let held = scenario::run_held(s, FULL_BRAKE, 2.0);
    harness::within("W3.1 speed 2 s after the stop", motion::speed(held[held.len - 1]), 0.0, 0.02);
    harness::within("W3.1 distance moved 2 s after the stop", length(held[held.len - 1].at.p - stopped.at.p), 0.0, 0.02);
}

fn brakes_by_the_pedal(spec: carspec::Spec) {
    var s = scenario::rolling(spec, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let total = 2.0 * (spec.front.pedal_brake_torque + spec.rear.pedal_brake_torque);
    let a = theory::brake_deceleration(spec, total);
    let trace = scenario::run_held(s, FULL_BRAKE, 2.5);
    let from = motion::at_time(trace, 0.3);
    let to = motion::at_time(trace, 2.5);
    harness::measure("W3.2 predicted deceleration", a);
    harness::near("W3.2 deceleration", (motion::speed(from) - motion::speed(to)) / (to.time - from.time), a, 0.08);
    // A wheel's spin falls behind the road's by an amount that follows the step, as it runs ahead under
    // the throttle (W2.1): none locks at either step, and at a quarter of it the lag is within the design's 10%.
    harness::within("W3.2 finding: largest wheel spin lag behind v / R at 60 Hz, as a share", spin_lag(trace, spec), 0.0, 0.2);
    var fine = scenario::rolling(spec, scenario::Config { step: 1.0 / 240.0 }, ROLL_SPEED);
    defer scenario::destroy(fine);
    harness::within("W3.2 largest wheel spin lag behind v / R at 240 Hz, as a share",
                    spin_lag(scenario::run_held(fine, FULL_BRAKE, 2.5), spec), 0.0, 0.1);
}

fn spin_lag(trace: scenario::Sample[:], spec: carspec::Spec) -> f32 {
    var worst: f32 = 0.0;
    for sample in trace {
        if sample.time >= 0.3 && motion::speed(sample) > 1.0 {
            for w in sample.wheels {
                worst = max(worst, abs(w.spin_speed * spec.tyre.radius / motion::speed(sample) - 1.0));
            }
        }
    }
    return worst;
}

fn brakes_by_the_handbrake(spec: carspec::Spec) {
    var s = scenario::rolling(spec, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let a = theory::rear_lock_deceleration(spec, s.config.gravity);
    let trace = scenario::run_held(s, HANDBRAKE, 1.5);
    let from = motion::at_time(trace, 0.3);
    let to = motion::at_time(trace, 1.5);
    harness::measure("W3.3 predicted deceleration", a);
    harness::near("W3.3 deceleration", (motion::speed(from) - motion::speed(to)) / (to.time - from.time), a, 0.12);
    var swing: f32 = 0.0;
    for sample in trace { swing = max(swing, abs(degrees(motion::heading(sample.at)))); }
    harness::within("W3.3 largest heading change in degrees", swing, 0.0, 15.0);
}

// The mean deceleration over the part of `trace` where `inside` holds of the chassis's z.
fn decelerates(trace: scenario::Sample[:], from_z: f32, to_z: f32) -> f32 {
    var first = trace[0];
    var last = trace[0];
    var found = false;
    for sample in trace {
        if sample.at.p.z >= from_z && sample.at.p.z <= to_z {
            if !found { first = sample; found = true; }
            last = sample;
        }
    }
    return (motion::speed(first) - motion::speed(last)) / (last.time - first.time);
}

// The pedal from 10 m/s over a patch of lesser grip. `mixing` is the rule that joins tyre and patch.
fn patch_deceleration(spec: carspec::Spec, mixing: i32, on_patch: bool) -> f32 {
    var s = scenario::rolling(spec, scenario::Config { friction_mixing: mixing }, PATCH_SPEED);
    defer scenario::destroy(s);
    let end = PATCH_START + PATCH_LENGTH;
    let _ = scenario::add_slab(s, float3 { 0.0, -0.5 + PATCH_RAISE, 0.5 * (PATCH_START + end) },
                               float3 { 20.0, 0.5, 0.5 * PATCH_LENGTH }, PATCH_FRICTION, physics::quat_identity);
    let trace = scenario::run_held(s, FULL_BRAKE, 1.5);
    if on_patch {
        // The chassis z at which all four wheels stand on the patch, the first moments of the braking left out.
        return decelerates(trace, PATCH_START - spec.rear.z + 0.3, end - spec.front.z - 0.2);
    }
    // Past the patch: the last wheel has left it, and the locked wheels have 0.3 s to spin up.
    var left: f32 = 0.0;
    for sample in trace {
        if sample.at.p.z + spec.rear.z > end && left == 0.0 { left = sample.time; }
    }
    return (motion::speed(motion::at_time(trace, left + 0.3)) - motion::speed(motion::at_time(trace, left + 0.8))) / 0.5;
}

fn brakes_on_a_patch(spec: carspec::Spec) {
    let g = scenario::Config {}.gravity;
    // The tyre's friction on the patch's, multiplied; every wheel locks, the pedal's torque being the more.
    let mu = spec.tyre.friction * PATCH_FRICTION;
    let total = 2.0 * (spec.front.pedal_brake_torque + spec.rear.pedal_brake_torque);
    let pedal = theory::brake_deceleration(spec, total);
    harness::near("W3.4 deceleration on the patch", patch_deceleration(spec, physics::MIX_MULTIPLY, true), mu * g, 0.12);
    harness::near("W3.4 deceleration after the patch", patch_deceleration(spec, physics::MIX_MULTIPLY, false), pedal, 0.12);
    // Control: Box3D's default, the geometric mean, which gives the patch more than the 0.31 asked.
    harness::measure("W3.4 control: deceleration on the patch under the default mixing rule",
                     patch_deceleration(spec, physics::MIX_DEFAULT, true));
    harness::measure("W3.4 control: geometric mean friction of the patch", sqrt(spec.tyre.friction * PATCH_FRICTION) * g);
}
