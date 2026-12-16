// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W3: braking from a roll. Locked wheels slide at the tyre's friction; the pedal's torque, short of it,
// slows the car as its torque says; the handbrake locks the rear alone; and a patch of lesser grip takes
// the friction the mixing rule makes of it.

namespace brake_tests;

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
    let r = fixtures::the_4x4();
    locks_and_slides(r);
    brakes_by_the_pedal(r);
    brakes_by_the_handbrake(r);
    brakes_on_a_patch(r);
}

fn locks_and_slides(r: rig::Rig) {
    var locking = r;
    for i in rig::CORNERS { locking.corners[i].brake.pedal = LOCKING_TORQUE; }
    var s = scenario::rolling(locking, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let g = s.config.gravity;
    let a = theory::grip_acceleration(r, g);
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
    harness::within("W3.1 heading change in degrees", abs(motion::degrees(motion::heading(stopped.at))), 0.0, 2.0);
    harness::within("W3.1 lateral displacement", abs(stopped.at.p.x), 0.0, 0.15);
    let dive = -motion::degrees(theory::squat(r, a, g));
    let pitch = motion::degrees(motion::mean(trace, 0.3, 1.2, motion::pitch_of));
    harness::within("W3.1 dive pitch in degrees", pitch, dive * 1.5, dive * 0.5);
    let held = scenario::run_held(s, FULL_BRAKE, 2.0);
    harness::within("W3.1 speed 2 s after the stop", motion::speed(held[held.len - 1]), 0.0, 0.02);
    harness::within("W3.1 distance moved 2 s after the stop", length(held[held.len - 1].at.p - stopped.at.p), 0.0, 0.02);
}

fn brakes_by_the_pedal(r: rig::Rig) {
    var s = scenario::rolling(r, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let a = theory::brake_deceleration(r, theory::pedal_torque(r), s.config.gravity);
    let trace = scenario::run_held(s, FULL_BRAKE, 2.5);
    let from = motion::at_time(trace, 0.3);
    let to = motion::at_time(trace, 2.5);
    harness::measure("W3.2 predicted deceleration", a);
    harness::near("W3.2 deceleration", (motion::speed(from) - motion::speed(to)) / (to.time - from.time), a, 0.08);
    // A wheel's spin falls behind the road's by an amount that follows the step, as it runs ahead under
    // the throttle (W2.1): none locks at either step, and at the game's the lag is within the design's 10%.
    // Each axle is read on its own, so a lock shows which. The lighter rear's grip in the dive and the
    // pedal's torque on it are measured beside, as the pedal outweighing the grip locks that wheel.
    let lighter = theory::lighter_rear(r);
    harness::measure("W3.2 the lighter rear wheel's grip torque in the dive", theory::rear_grip_torque(r, a, s.config.gravity));
    harness::measure("W3.2 the pedal's torque at the lighter rear wheel", r.corners[lighter].brake.pedal);
    harness::within("W3.2 largest front wheel spin lag behind v / R at 60 Hz, as a share", spin_lag(trace, r, rig::FRONT_LEFT, rig::REAR_LEFT), 0.0, 0.2);
    harness::within("W3.2 largest rear wheel spin lag behind v / R at 60 Hz, as a share", spin_lag(trace, r, rig::REAR_LEFT, rig::CORNERS), 0.0, 0.2);
    var fine = scenario::rolling(r, scenario::the_games(), ROLL_SPEED);
    defer scenario::destroy(fine);
    let fine_trace = scenario::run_held(fine, FULL_BRAKE, 2.5);
    harness::within("W3.2 largest front wheel spin lag behind v / R at the game's step, as a share", spin_lag(fine_trace, r, rig::FRONT_LEFT, rig::REAR_LEFT), 0.0, 0.1);
    harness::within("W3.2 largest rear wheel spin lag behind v / R at the game's step, as a share", spin_lag(fine_trace, r, rig::REAR_LEFT, rig::CORNERS), 0.0, 0.1);
    // Which wheels lock, and which way an unlocked one errs: each wheel's spin against the road's, signed,
    // 1 rolling, 0 locked, below 0 turning backwards.
    for i in rig::CORNERS {
        let coarse = spin_ratios(trace, r, i);
        let game = spin_ratios(fine_trace, r, i);
        harness::measure(str("W3.2 the ", rig::CORNER_NAMES[i], " wheel's least spin as a share of v / R, 60 Hz"), coarse.x);
        harness::measure(str("W3.2 the ", rig::CORNER_NAMES[i], " wheel's most spin as a share of v / R, 60 Hz"), coarse.y);
        harness::measure(str("W3.2 the ", rig::CORNER_NAMES[i], " wheel's least spin as a share of v / R, the game's step"), game.x);
        harness::measure(str("W3.2 the ", rig::CORNER_NAMES[i], " wheel's most spin as a share of v / R, the game's step"), game.y);
    }
}

// Whether `sample` is in the part of a stop where the wheels' spin is read: past the pedal's first blow and
// still moving.
fn braking(sample: scenario::Sample) -> bool {
    return sample.time >= 0.3 && motion::speed(sample) > 1.0;
}

// Wheel `i`'s spin as a share of the road's, signed.
fn spin_ratio(sample: scenario::Sample, r: rig::Rig, i: i64) -> f32 {
    return sample.wheels[i].spin_speed * r.corners[i].tyre.radius / motion::speed(sample);
}

// The largest lag of the spin of the wheels from `first` up to `end` behind the road's.
fn spin_lag(trace: scenario::Sample[:], r: rig::Rig, first: i64, end: i64) -> f32 {
    var worst: f32 = 0.0;
    for sample in trace {
        if braking(sample) {
            for i in first..end { worst = max(worst, abs(spin_ratio(sample, r, i) - 1.0)); }
        }
    }
    return worst;
}

// The least and most of wheel `i`'s signed spin ratio while braking.
fn spin_ratios(trace: scenario::Sample[:], r: rig::Rig, i: i64) -> float2 {
    var range = float2 { 100.0, -100.0 };
    for sample in trace {
        if braking(sample) {
            let ratio = spin_ratio(sample, r, i);
            range = float2 { min(range.x, ratio), max(range.y, ratio) };
        }
    }
    return range;
}

fn brakes_by_the_handbrake(r: rig::Rig) {
    var s = scenario::rolling(r, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let a = theory::rear_lock_deceleration(r, s.config.gravity);
    let trace = scenario::run_held(s, HANDBRAKE, 1.5);
    let from = motion::at_time(trace, 0.3);
    let to = motion::at_time(trace, 1.5);
    harness::measure("W3.3 predicted deceleration", a);
    harness::near("W3.3 deceleration", (motion::speed(from) - motion::speed(to)) / (to.time - from.time), a, 0.12);
    var swing: f32 = 0.0;
    for sample in trace { swing = max(swing, abs(motion::degrees(motion::heading(sample.at)))); }
    harness::within("W3.3 largest heading change in degrees", swing, 0.0, 15.0);
}

// The mean deceleration over the part of `trace` where the chassis's z is from `from_z` to `to_z`.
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
fn patch_deceleration(r: rig::Rig, mixing: i32, on_patch: bool) -> f32 {
    var s = scenario::rolling(r, scenario::Config { friction_mixing: mixing }, PATCH_SPEED);
    defer scenario::destroy(s);
    let end = PATCH_START + PATCH_LENGTH;
    let _ = scenario::add_slab(s, float3 { 0.0, -0.5 + PATCH_RAISE, 0.5 * (PATCH_START + end) },
                               float3 { 20.0, 0.5, 0.5 * PATCH_LENGTH }, PATCH_FRICTION, physics::quat_identity);
    let trace = scenario::run_held(s, FULL_BRAKE, 1.5);
    if on_patch {
        // The chassis z at which all four wheels stand on the patch, the first moments of the braking left out.
        return decelerates(trace, PATCH_START - rig::rear_z(r) + 0.3, end - rig::front_z(r) - 0.2);
    }
    // Past the patch: the last wheel has left it, and the locked wheels have 0.3 s to spin up.
    var left: f32 = 0.0;
    for sample in trace {
        if sample.at.p.z + rig::rear_z(r) > end && left == 0.0 { left = sample.time; }
    }
    return (motion::speed(motion::at_time(trace, left + 0.3)) - motion::speed(motion::at_time(trace, left + 0.8))) / 0.5;
}

fn brakes_on_a_patch(r: rig::Rig) {
    let g = scenario::Config {}.gravity;
    // The tyre's friction on the patch's, multiplied; every wheel locks, the pedal's torque being the more.
    let mu = theory::tyre(r).friction * PATCH_FRICTION;
    let pedal = theory::brake_deceleration(r, theory::pedal_torque(r), g);
    harness::near("W3.4 deceleration on the patch", patch_deceleration(r, physics::MIX_MULTIPLY, true), mu * g, 0.12);
    harness::near("W3.4 deceleration after the patch", patch_deceleration(r, physics::MIX_MULTIPLY, false), pedal, 0.12);
    // Control: Box3D's default, the geometric mean, which gives the patch more than the 0.31 asked.
    harness::measure("W3.4 control: deceleration on the patch under the default mixing rule",
                     patch_deceleration(r, physics::MIX_DEFAULT, true));
    harness::measure("W3.4 control: geometric mean friction of the patch", sqrt(theory::tyre(r).friction * PATCH_FRICTION) * g);
}
