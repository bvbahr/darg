// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W7: the grip changes under a car in a corner. A patch of lesser grip takes the car wide by what the
// patch can give, the car does not spin, and grip returns when it leaves; switching the friction of a
// shape under the car's wheels is a different thing, and is measured beside it.

namespace grip_tests;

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

let SPEED:   f32 = 6.5;
let COMMAND: f32 = 0.5;
// Low enough that the 4x4, whose long wheelbase turns a wide circle at COMMAND, still corners on plain
// ground well over the patch's limit.
let PATCH_FRICTION: f32 = 0.35;
let PATCH_Z:        f32 = 6.0;
let PATCH_LENGTH:   f32 = 14.0;
let PATCH_X_START:  f32 = -4.0;
let PATCH_X_END:    f32 = 8.0;
let PATCH_RAISE:    f32 = 0.002;
let SWITCH_AT:      f32 = 1.0;
let SECONDS:        f32 = 5.0;
// The tyres take this long to find a new slip after the grip changes.
let SETTLING:     f32 = 0.3;
let MIN_ON_PATCH: f32 = 0.5;
let BEFORE_FROM:  f32 = 0.4;
let BEFORE_TO:    f32 = 0.65;

fn run() {
    let r = fixtures::the_4x4();
    holds_on_a_patch(r);
    switches_the_ground(r);
}

fn left(amount: f32) -> car::Controls {
    return car::Controls { steer: amount, throttle: 0.0, brake: 0.0, handbrake: 0.0 };
}

// A run of the corner on the plain ground, over the patch, or with the ground's own friction switched
// at `SWITCH_AT`.
fn cornering(r: rig::Rig, patch: bool, switch: bool) -> scenario::Sample[>..] {
    var s = scenario::rolling(scenario::without_engine_braking(r), scenario::Config {}, SPEED);
    defer scenario::destroy(s);
    if patch {
        let _ = scenario::add_slab(s, float3 { 0.5 * (PATCH_X_END + PATCH_X_START), -0.5 + PATCH_RAISE, PATCH_Z + 0.5 * PATCH_LENGTH },
                                   float3 { 0.5 * (PATCH_X_END - PATCH_X_START), 0.5, 0.5 * PATCH_LENGTH }, PATCH_FRICTION, physics::quat_identity);
    }
    var trace: scenario::Sample[>..] = [];
    trace.push(scenario::sample(s));
    for _ in (SECONDS / s.config.step + 0.5) as i64 {
        if switch && s.tick == (SWITCH_AT / s.config.step + 0.5) as i64 {
            for shape in physics::shapes(s.ground) { physics::set_friction(shape, PATCH_FRICTION); }
        }
        scenario::step(s, left(COMMAND));
        trace.push(scenario::sample(s));
    }
    return trace;
}

// The acceleration across the travel, to its left, averaged over the steps of the window.
fn across(trace: scenario::Sample[:], from: f32, to: f32) -> f32 {
    return motion::mean_acceleration(trace, from, to).across;
}

// Whether a wheel's centre is over the patch, widened by `reach` all round: the tyre's radius for a wheel
// that touches it, nothing for one that is wholly on it.
fn over_patch(hub: float3, reach: f32) -> bool {
    return hub.x >= PATCH_X_START - reach && hub.x <= PATCH_X_END + reach
        && hub.z >= PATCH_Z - reach && hub.z <= PATCH_Z + PATCH_LENGTH + reach;
}

// The seconds, first and last, at which the wheels' centres were over the patch: every wheel at once
// (`all`), and any wheel at all (`any`). Zero length when it never happened.
struct Presence { all_from: f32, all_to: f32, any_from: f32, any_to: f32, seen: bool }

fn presence(trace: scenario::Sample[:], radius: f32) -> Presence {
    var p = Presence { all_from: 0.0, all_to: 0.0, any_from: 0.0, any_to: 0.0, seen: false };
    var all_seen = false;
    for sample in trace {
        var on = 0;
        var touching = 0;
        for w in sample.wheels {
            if over_patch(w.hub, 0.0) { on++; }
            if over_patch(w.hub, radius) { touching++; }
        }
        if touching > 0 {
            if !p.seen { p.any_from = sample.time; p.seen = true; }
            p.any_to = sample.time;
        }
        if on == 4 {
            if !all_seen { p.all_from = sample.time; all_seen = true; }
            p.all_to = sample.time;
        }
    }
    return p;
}

fn holds_on_a_patch(r: rig::Rig) {
    let clear = cornering(r, false, false);
    let trace = cornering(r, true, false);
    let g = scenario::Config {}.gravity;
    let limit = theory::tyre(r).friction * PATCH_FRICTION * g;
    let curvature = theory::curvature(r, theory::tan_steer(r, COMMAND));
    // Before the patch: the lateral acceleration the bicycle's curvature asks at the speed the car then has.
    let there = presence(trace, theory::tyre(r).radius);
    harness::check("W7.1 the pre-patch window ends before any wheel is on the patch", there.seen && there.any_from > BEFORE_TO);
    let before = across(trace, BEFORE_FROM, BEFORE_TO);
    let speed = motion::ground_speed(motion::at_time(trace, 0.5 * (BEFORE_FROM + BEFORE_TO)));
    harness::measure("W7.1 predicted lateral acceleration at the speed then", curvature * speed * speed);
    harness::within("W7.1 lateral acceleration before the patch, as a share of the bicycle's", before / (curvature * speed * speed), 0.6, 1.1);
    harness::measure("W7.1 any wheel first on the patch", there.any_from);
    harness::measure("W7.1 all four wheels first on the patch", there.all_from);
    harness::measure("W7.1 all four wheels last on the patch", there.all_to);
    harness::measure("W7.1 any wheel last on the patch", there.any_to);
    harness::check("W7.1 the wheels meet the patch and leave it", there.seen && there.any_to < SECONDS - 1.0);
    harness::within("W7.1 seconds with all four wheels on the patch", there.all_to - there.all_from, MIN_ON_PATCH, SECONDS);
    let from = there.all_from + SETTLING;
    let on = across(trace, from, there.all_to);
    let control = across(clear, from, there.all_to);
    harness::measure("W7.1 control: lateral acceleration on plain ground, same window", control);
    harness::within("W7.1 lateral acceleration on the patch as a share of its limit", on / limit, 0.8, 1.2);
    // The plain ground would give the car more than the patch's limit; the patch must take that away.
    harness::within("W7.1 lateral acceleration on the patch as a share of the plain ground's", on / control, 0.5, 0.88);
    harness::measure("W7.1 side-slip on the patch in degrees", motion::degrees(motion::sideslip_of(motion::at_time(trace, there.all_to))));
    var yaw:  f32 = 0.0;
    var roll: f32 = 0.0;
    var spin: f32 = 0.0;
    var lean: f32 = 0.0;
    var finite = true;
    for sample in trace {
        yaw = max(yaw, abs(motion::yaw_rate(sample)));
        roll = max(roll, abs(motion::degrees(motion::roll(sample.at))));
        spin = max(spin, length(sample.spin));
        lean = max(lean, motion::lean_degrees(sample.at));
        finite = finite && motion::finite(sample);
    }
    let steady = abs(motion::yaw_rate(motion::at_time(trace, BEFORE_TO)));
    harness::check("W7.1: every state stays finite", finite);
    harness::within("W7.1 peak yaw rate as a share of the steady rate", yaw / steady, 0.0, 1.5);
    harness::within("W7.1 largest roll in degrees", roll, 0.0, 12.0);
    harness::within("W7.1 largest lean of the chassis' up in degrees", lean, 0.0, 12.0);
    harness::within("W7.1 peak chassis angular velocity", spin, 0.0, 3.0);
    let after = min(there.any_to + 1.0, SECONDS);
    harness::within("W7.1 side-slip 1 s after the patch, in degrees", abs(motion::degrees(motion::sideslip_of(motion::at_time(trace, after)))), 0.0, 5.0);
}

// The friction of the ground's own shape changed in the middle of the corner. The run is the same as one
// with no switch up to the switch, bit for bit, so the difference after it is the switch's.
fn switches_the_ground(r: rig::Rig) {
    let held = cornering(r, false, false);
    let switched = cornering(r, false, true);
    let g = scenario::Config {}.gravity;
    let limit = theory::tyre(r).friction * PATCH_FRICTION * g;
    let step = scenario::Config {}.step;
    let at = (SWITCH_AT / step + 0.5) as i64;
    // Sample `at` is the state the switch is applied to, so the two agree through it and part at the next.
    harness::check("W7.2 the two runs are the same up to and including the switch's sample", same_until(held, switched, at + 1));
    let first = across(switched, SWITCH_AT, SWITCH_AT + 0.1);
    let first_held = across(held, SWITCH_AT, SWITCH_AT + 0.1);
    harness::measure("W7.2 lateral acceleration in the 0.1 s after the switch", first);
    harness::measure("W7.2 control: the same with no switch", first_held);
    harness::measure("W7.2 the new friction's limit", limit);
    harness::check("W7.2 the next step already differs from the control", motion::at_time(switched, SWITCH_AT + step).velocity != motion::at_time(held, SWITCH_AT + step).velocity);
    harness::within("W7.2 lateral acceleration in the 0.1 s after the switch, as a share of the control's", first / first_held, 0.4, 0.85);
    harness::check("W7.2 the control stays over the new limit", across(held, SWITCH_AT + SETTLING, SWITCH_AT + 1.5) > 1.1 * limit);
    let settled = across(switched, SWITCH_AT + SETTLING, SWITCH_AT + 1.5);
    harness::within("W7.2 lateral acceleration once settled, as a share of the new limit", settled / limit, 0.8, 1.2);
    harness::within("W7.2 lateral acceleration once settled, as a share of the control's", settled / across(held, SWITCH_AT + SETTLING, SWITCH_AT + 1.5), 0.5, 0.88);
}

fn same_until(a: scenario::Sample[:], b: scenario::Sample[:], count: i64) -> bool {
    for i in count {
        if a[i].velocity != b[i].velocity || a[i].at.p != b[i].at.p { return false; }
    }
    return true;
}
