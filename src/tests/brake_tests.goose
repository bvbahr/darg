// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W3: braking from a roll. Locked wheels slide at the tyre's friction; the pedal's torque, short of it,
// slows the car as its torque says; the handbrake locks the rear alone; and a patch of lesser grip takes
// the friction the mixing rule makes of it.

namespace brake_tests;

import assembly;
import car;
import frame;
import glb;
import mass;
import math;
import physics;
import rig;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import tests.theory;
import tuning;
import vec;
import vehicle;
import wheel;

let ROLL_SPEED:  f32 = 15.0;
let PATCH_SPEED: f32 = 10.0;
let FULL_BRAKE = car::Controls { brake: 1.0, throttle: 0.0, handbrake: 0.0, steer: 0.0 };
let HANDBRAKE = car::Controls { handbrake: 1.0, throttle: 0.0, brake: 0.0, steer: 0.0 };
// The pedal's share at which the lighter rear's torque is well under its grip in the dive (W3.2).
let UNDER_GRIP: f32 = 0.8;
// A wheel whose spin falls within this share of the road's of nothing is locked; one that never falls
// under ROLLING rolls. ROLLING sits under the least the three rolling wheels show under the full pedal
// (the rear right's 0.807 at 60 Hz, 0.925 at the game's step) by a margin for the step's noise, and far
// over a locking wheel's.
let LOCKED:  f32 = 0.05;
let ROLLING: f32 = 0.75;
// A brake torque above what any tyre's grip holds: every wheel locks.
let LOCKING_TORQUE: f32 = 3000.0;
let PATCH_FRICTION: f32 = 0.4;
let PATCH_START:    f32 = -2.0;
let PATCH_LENGTH:   f32 = 6.0;
// The patch stands this far above the ground, so that a wheel is on one or the other and never both.
let PATCH_RAISE: f32 = 0.002;

// The reference balance of G5 and G6, per wheel: its rear's pedal torque is under the lighter rear's grip in the
// dive, where skelly's 850 is over it.
let REFERENCE_FRONT: f32 = 1000.0;
let REFERENCE_REAR:  f32 = 600.0;

fn run() {
    let r = fixtures::the_4x4();
    locks_and_slides(r);
    // W3.2 is re-derived for the scale: the prediction takes the rig's pedal torques, and whether the lighter
    // rear locks follows from them against its grip. Skelly's 850 against that grip locks the rear left wheel
    // with the front and rear shafts independent; with the transfer case's coupling the rear shaft passes the
    // excess to the front, and no wheel locks.
    brakes_by_the_pedal(r, "skelly's brakes", true);
    brakes_by_the_pedal(scenario::uncoupled(r), "skelly's brakes, centre coupling bypassed", false);
    let reference = fixtures::the_4x4_with_brakes(REFERENCE_FRONT, REFERENCE_REAR);
    brakes_by_the_pedal(reference, "the reference brakes", true);
    brakes_by_the_pedal(scenario::uncoupled(reference), "the reference brakes, centre coupling bypassed", false);
    the_scale_reaches_the_wheels(r);
    refuses_a_scale_of_infinite_torque();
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
    harness::within("W3.1 speed 2 s after the stop", motion::speed(held[held.len - 1]), -0.02, 0.02);
    harness::within("W3.1 distance moved 2 s after the stop", length(held[held.len - 1].at.p - stopped.at.p), 0.0, 0.02);
}

// The tuning's brake scale reaches the wheels: a car rebuilt from a tuning that scales the brakes, as the game's
// reload rebuilds it (rig::read), commands each wheel its pedal torque scaled and its handbrake's as it was.
fn the_scale_reaches_the_wheels(r: rig::Rig) {
    let valid = fixtures::text(fixtures::TUNING_PATH);
    let t, err = tuning::load_overridden(valid, "{\"vehicle\": {\"brake_scale\": {\"front\": 1.5, \"rear\": 0.5}}}");
    harness::check(str("W3.5 the scaled tuning loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let scaled, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    harness::check(str("W3.5 the car is rebuilt from the scaled tuning: ", refusal), refusal.len == 0);
    var s = scenario::at_rest(scaled, scenario::Config {});
    defer scenario::destroy(s);
    for i in rig::CORNERS {
        let by = if i < rig::REAR_LEFT { 1.5 } else { 0.5 };
        let torque = car::plan(s.car, FULL_BRAKE, s.config.step)[i].brake_torque;
        harness::near(str("W3.5 the ", rig::CORNER_NAMES[i], " wheel's pedal torque is its typed value scaled, N m"),
                      torque, by * r.corners[i].brake.pedal, 0.0001);
        harness::check(str("W3.5 the ", rig::CORNER_NAMES[i], " wheel's handbrake torque is not scaled"),
                       scaled.corners[i].brake.handbrake == r.corners[i].brake.handbrake);
    }
    harness::check("W3.5 the rear's scaled pedal is the rig's, not a copy of the front's",
                   scaled.corners[rig::REAR_LEFT].brake.pedal != scaled.corners[rig::FRONT_LEFT].brake.pedal);
}

// A scale that is positive and finite but multiplies a pedal torque out of range loads, yet the rig refuses it,
// naming the key, as the F5 reload checks a rig: the drive stays on the rig it has.
fn refuses_a_scale_of_infinite_torque() {
    let valid = fixtures::text(fixtures::TUNING_PATH);
    refuses_a_huge_scale(valid, "front", "{\"vehicle\": {\"brake_scale\": {\"front\": 1e36}}}");
    refuses_a_huge_scale(valid, "rear", "{\"vehicle\": {\"brake_scale\": {\"rear\": 1e36}}}");
}

fn refuses_a_huge_scale(valid: u8[:], axle: const u8[:], over: const u8[:]) {
    let t, err = tuning::load_overridden(valid, over);
    harness::check(str("W3.5 a ", axle, " brake scale of 1e36 loads: ", err), err.len == 0);
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let rebuilt, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    harness::check(str("W3.5 the rig refuses a ", axle, " brake scale of 1e36, naming the key: ", refusal),
                   find(refusal, str("vehicle.brake_scale.", axle)) >= 0);
    harness::check(str("W3.5 the refused ", axle, " rig has no corners"), rebuilt.corners[0].tyre.radius == 0.0);
}

// The pedal's own stop: the engine's braking adds to the rear shaft's and so locks a wheel the pedal alone leaves
// rolling, which G5 holds the stop to with it, so the rig here has none.
fn brakes_by_the_pedal(pedal_only: rig::Rig, label: const u8[:], coupled: bool) {
    let r = scenario::without_engine_braking(pedal_only);
    var s = scenario::rolling(r, scenario::Config {}, ROLL_SPEED);
    defer scenario::destroy(s);
    let a = theory::brake_deceleration(r, theory::pedal_torque(r), s.config.gravity);
    let trace = scenario::run_held(s, FULL_BRAKE, 2.5);
    let from = motion::at_time(trace, 0.3);
    let to = motion::at_time(trace, 2.5);
    harness::measure(str("W3.2 predicted deceleration, ", label), a);
    harness::near(str("W3.2 deceleration, ", label), (motion::speed(from) - motion::speed(to)) / (to.time - from.time), a, 0.08);
    // The full pedal outweighs the lighter rear's grip in the dive (skelly's 850 N m against about 811),
    // so that wheel locks, and it alone: each wheel's spin against the road's, signed, 1 rolling, 0 locked,
    // below 0 turning backwards.
    let lighter = theory::lighter_rear(r);
    let grip = theory::rear_grip_torque(r, a, s.config.gravity);
    harness::measure(str("W3.2 the lighter rear wheel's grip torque in the dive, ", label), grip);
    harness::measure(str("W3.2 the pedal's torque at the lighter rear wheel, ", label), r.corners[lighter].brake.pedal);
    // Whether the lighter rear locks follows from its pedal torque against that grip, whatever the scale, unless
    // the centre coupling takes the excess to the front.
    let locking = !coupled && r.corners[lighter].brake.pedal > grip;
    var fine = scenario::rolling(r, scenario::the_games(), ROLL_SPEED);
    defer scenario::destroy(fine);
    let fine_trace = scenario::run_held(fine, FULL_BRAKE, 2.5);
    locks_where_the_pedal_outweighs_the_grip(trace, r, lighter, locking, str("60 Hz, ", label));
    locks_where_the_pedal_outweighs_the_grip(fine_trace, r, lighter, locking, str("the game's step, ", label));
    // Under its grip a wheel's spin falls behind the road's by an amount that follows the step, as it runs
    // ahead under the throttle (W2.1): within the design's 20% at 60 Hz and 10% at the game's step.
    lags_under_the_grip(r, scenario::Config {}, str("60 Hz, ", label), 0.2);
    lags_under_the_grip(r, scenario::the_games(), str("the game's step, ", label), 0.1);
}

// The full pedal locks the lighter rear wheel `lighter` if its torque outweighs the grip (`locking`), its least
// spin falling to nothing, and leaves the other three rolling; with no wheel outweighed all four roll.
fn locks_where_the_pedal_outweighs_the_grip(trace: scenario::Sample[:], r: rig::Rig, lighter: i64, locking: bool, name: const u8[:]) {
    reads_a_stop(trace, str("W3.2 full pedal, ", name));
    for i in rig::CORNERS {
        let range = spin_ratios(trace, r, i);
        harness::measure(str("W3.2 full pedal: the ", rig::CORNER_NAMES[i], " wheel's most spin as a share of v / R, ", name), range.y);
        if i == lighter && locking {
            harness::within(str("W3.2 full pedal: the lighter rear, the ", rig::CORNER_NAMES[i], ", locks: its least spin as a share of v / R, ", name),
                            range.x, -LOCKED, LOCKED);
        } else {
            harness::within(str("W3.2 full pedal: the ", rig::CORNER_NAMES[i], " wheel rolls: its least spin as a share of v / R, ", name),
                            range.x, ROLLING, 1.1);
        }
    }
}

// A stop at a pedal under every wheel's grip, under `config`: the lighter rear's pedal torque is checked
// under its grip in the dive, and each axle's lag is within `bound`.
fn lags_under_the_grip(r: rig::Rig, config: scenario::Config, name: const u8[:], bound: f32) {
    var s = scenario::rolling(r, config, ROLL_SPEED);
    defer scenario::destroy(s);
    let lighter = theory::lighter_rear(r);
    let a = theory::brake_deceleration(r, UNDER_GRIP * theory::pedal_torque(r), s.config.gravity);
    harness::check(str("W3.2 under the grip: the lighter rear's pedal torque is under its grip in the dive, ", name),
                   UNDER_GRIP * r.corners[lighter].brake.pedal < theory::rear_grip_torque(r, a, s.config.gravity));
    let trace = scenario::run_held(s, car::Controls { brake: UNDER_GRIP, throttle: 0.0, handbrake: 0.0, steer: 0.0 }, 2.5);
    reads_a_stop(trace, str("W3.2 under the grip, ", name));
    harness::within(str("W3.2 under the grip: largest front wheel spin lag behind v / R, as a share, ", name),
                    spin_lag(trace, r, rig::FRONT_LEFT, rig::REAR_LEFT), 0.0, bound);
    harness::within(str("W3.2 under the grip: largest rear wheel spin lag behind v / R, as a share, ", name),
                    spin_lag(trace, r, rig::REAR_LEFT, rig::CORNERS), 0.0, bound);
}

// Whether `sample` is in the part of a stop where the wheels' spin is read: past the pedal's first blow and
// still moving.
fn braking(sample: scenario::Sample) -> bool {
    return sample.time >= 0.3 && motion::speed(sample) > 1.0;
}

// The stop `trace` has samples to read the wheels' spin from, so a lag or ratio read from none of them,
// its starting value, cannot pass for a measure.
fn reads_a_stop(trace: scenario::Sample[:], name: const u8[:]) {
    var count = 0;
    for sample in trace {
        if braking(sample) { count += 1; }
    }
    harness::check(str(name, ": the stop has samples to read the spin from"), count > 0);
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

// The handbrake brakes the rear wheels alone. With the front and rear shafts independent the rear locks and the
// car slows as the locked rear's grip says; with the transfer case's coupling the rear shaft takes the front
// shaft's wheels down with it, so every wheel slows (none locks in the 1.5 s) and the car slows more than the
// rear's grip alone gives, by no more than all four tyres' (W3.3).
fn brakes_by_the_handbrake(r: rig::Rig) {
    let rear_alone = theory::rear_lock_deceleration(r, scenario::Config {}.gravity);
    let all_four = theory::grip_acceleration(r, scenario::Config {}.gravity);
    for coupled in [false, true] {
        let rig_under_test = if coupled { r } else { scenario::uncoupled(r) };
        let label = if coupled { "coupled" } else { "uncoupled" };
        var s = scenario::rolling(rig_under_test, scenario::Config {}, ROLL_SPEED);
        defer scenario::destroy(s);
        let trace = scenario::run_held(s, HANDBRAKE, 1.5);
        let from = motion::at_time(trace, 0.3);
        let to = motion::at_time(trace, 1.5);
        let a = (motion::speed(from) - motion::speed(to)) / (to.time - from.time);
        harness::measure(str("W3.3 predicted deceleration, rear locked alone, ", label), rear_alone);
        if coupled {
            harness::within("W3.3 deceleration with the centre coupling, as a share of the rear locked alone's", a / rear_alone, 1.3, all_four / rear_alone);
            var front_least: f32 = 100.0;
            for sample in trace {
                if braking(sample) {
                    front_least = min(front_least, min(spin_ratio(sample, r, rig::FRONT_LEFT), spin_ratio(sample, r, rig::FRONT_RIGHT)));
                }
            }
            harness::within("W3.3 the coupling slows the front wheels: their least spin as a share of v / R", front_least, 0.5, 0.95);
        } else {
            harness::near("W3.3 deceleration, uncoupled", a, rear_alone, 0.12);
        }
        var swing: f32 = 0.0;
        for sample in trace { swing = max(swing, abs(motion::degrees(motion::heading(sample.at)))); }
        harness::within(str("W3.3 largest heading change in degrees, ", label), swing, 0.0, 15.0);
    }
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
