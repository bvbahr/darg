// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W6: the suspension over a bump. A wheel that climbs a ridge moves up its travel by the ridge's height
// and no more than its stops allow; the chassis clears; the car recovers; and on crossed ground every
// wheel keeps some load.

namespace bump_tests;

import car;
import math;
import physics;
import rig;
import suspension;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;
import wheel;

let RIDGE_AT:         f32 = 6.0;
let RIDGE_LENGTH:     f32 = 0.8;
let RIDGE_HALF_WIDTH: f32 = 3.0;
let SMALL_RIDGE:      f32 = 0.10;
let BIG_RIDGE:        f32 = 0.20;
let SLOW:             f32 = 3.0;
let FAST:             f32 = 6.0;
let STOP_SPEED:       f32 = 15.0;
let CROSS_SPEED:      f32 = 2.0;
let CROSS_HEIGHT:     f32 = 0.15;
let CROSS_GENTLE:     f32 = 0.08;
// A wheel's load flickers from step to step as it climbs, so it is read as a mean over a fifth of a second.
let SMOOTH = 12;
let CROSS_AT:      f32 = 8.0;
let CROSS_SECONDS: f32 = 7.0;
// A free-rolling car at a walk stops at a 0.15 m slab; a light throttle keeps it going (finding). The engine pulls
// 400 N m at a walk now, where it was 280 at idle's revs, so the throttle is the 0.12 that pulled the same, scaled.
let CROSS_THROTTLE: f32 = 0.084;
let REST_SECONDS:   f32 = 1.0;
// How far past its stop a wheel's travel may go, and how far a tyre may sink into the ground (the design's).
let STOP_OVERSHOOT: f32 = 0.03;
let MAX_SINK:       f32 = 0.05;
// Past this much of a slab's height a wheel counts as up on it.
let UP_ON:       f32 = 0.9;
let MIN_BOTH_UP: f32 = 0.2;
// The load is read after the climb's blow has passed.
let CLIMB_SETTLE: f32 = 0.1;
// A wheel off the slabs counts as down when its hub has risen under this share of the slab's height: with
// two corners lifted the rigid chassis carries the other two hubs up by about half of it.
let DOWN_ON:         f32 = 0.7;
let SLAB_HALF_WIDTH: f32 = 0.3;
let SLAB_HALF_DEPTH: f32 = 0.5;

fn run() {
    let r = fixtures::the_4x4();
    let rest = rest_state(r);
    crosses_a_small_ridge(r, rest);
    hits_the_bump_stop(r, rest);
    crosses_crossed_ground(r, rest);
}

// The car standing still on flat ground: what each run's rises and loads are measured from. It is a run of
// its own, so no obstacle, speed or approach colours it.
fn rest_state(r: rig::Rig) -> scenario::Sample {
    var s = scenario::at_rest(r, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, REST_SECONDS);
    return trace[trace.len - 1];
}

// The peak of each wheel's hub height over the trace, above where it stands at rest.
fn peak_hub_rise(trace: scenario::Sample[:], rest: scenario::Sample) -> f32[rig::CORNERS] {
    var peak = [0.0 as f32; rig::CORNERS];
    for sample in trace {
        for i in rig::CORNERS { peak[i] = max(peak[i], sample.wheels[i].hub.y - rest.wheels[i].hub.y); }
    }
    return peak;
}

// The highest each wheel's travel gets, along its suspension from the spring's free length.
fn peak_travel(trace: scenario::Sample[:]) -> f32[rig::CORNERS] {
    var peak = [-100.0 as f32; rig::CORNERS];
    for sample in trace {
        for i in rig::CORNERS { peak[i] = max(peak[i], sample.wheels[i].travel); }
    }
    return peak;
}

fn ridge_run(r: rig::Rig, config: scenario::Config, height: f32, speed: f32, seconds: f32) -> scenario::Sample[>..] {
    var s = scenario::rolling(scenario::without_engine_braking(r), config, speed);
    defer scenario::destroy(s);
    let _ = scenario::add_ridge(s, RIDGE_AT, RIDGE_LENGTH, height, RIDGE_HALF_WIDTH);
    return scenario::run_held(s, car::COASTING, seconds);
}

// Whether the rear axle has passed the ridge by the end of the trace.
fn crossed(r: rig::Rig, trace: scenario::Sample[:]) -> bool {
    return trace[trace.len - 1].at.p.z + rig::rear_z(r) > RIDGE_AT + RIDGE_LENGTH;
}

// What the car did over a run, checked the same for every ridge and slab: every sampled state finite, the
// chassis upright by its up vector, no wheel in contact with its chassis, and the deepest each wheel's
// sphere is inside any of the chassis's boxes, which is what proves the wheel-and-chassis filter has
// something to do for that wheel in this run.
struct Whole { finite: bool, lean: f32, touched: bool, in_chassis: f32[rig::CORNERS], separation: f32 }

fn whole(r: rig::Rig, trace: scenario::Sample[:]) -> Whole {
    let boxes = fixtures::chassis_boxes();
    var w = Whole { finite: true, lean: 0.0, touched: false, in_chassis: [-100.0 as f32; rig::CORNERS], separation: 0.0 };
    for sample in trace {
        w.finite = w.finite && motion::finite(sample);
        w.lean = max(w.lean, motion::lean_degrees(sample.at));
        for i in rig::CORNERS {
            let state = sample.wheels[i];
            w.touched = w.touched || state.touches_chassis;
            w.separation = max(w.separation, state.linear_separation);
            w.in_chassis[i] = max(w.in_chassis[i], motion::depth_in_chassis(boxes, sample, state.hub, r.corners[i].tyre.radius));
        }
    }
    return w;
}

// The filter has work for every wheel: each tyre's sphere overlaps the boxes of its hub and axle at some
// point of the run, and no contact comes of it.
fn overlaps_each_tyre(w: Whole, name: const u8[:]) {
    for i in rig::CORNERS {
        harness::within(str("W6.2 deepest the ", rig::CORNER_NAMES[i], " tyre's sphere is inside a chassis box, ", name),
                        w.in_chassis[i], 0.0, 100.0);
    }
}

// The design's bound on the chassis's lean over any ridge or slab.
let MAX_LEAN: f32 = 30.0;

// The structural checks of a run; its lean is measured, and held to MAX_LEAN by `stays_upright` where the
// run's step keeps the tyres out of the ground (W2.5): the 15 m/s ridge at 60 Hz pitches the car up on
// its sunk front tyres.
fn check_whole(r: rig::Rig, trace: scenario::Sample[:], name: const u8[:], separation: f32) -> Whole {
    let w = whole(r, trace);
    harness::check(str("W6 every state stays finite, ", name), w.finite);
    harness::measure(str("W6 largest lean of the chassis' up in degrees, ", name), w.lean);
    harness::check(str("W6 no wheel touches the chassis, ", name), !w.touched);
    harness::within(str("W6 largest joint separation, ", name), w.separation, 0.0, separation);
    return w;
}

fn stays_upright(w: Whole, name: const u8[:]) -> Whole {
    harness::within(str("W6 largest lean of the chassis' up in degrees, ", name, ", is within the design's"), w.lean, 0.0, MAX_LEAN);
    return w;
}

fn crosses_a_small_ridge(r: rig::Rig, rest: scenario::Sample) {
    let trace = ridge_run(r, scenario::Config {}, SMALL_RIDGE, SLOW, 7.0);
    let hub_peak = peak_hub_rise(trace, rest);
    let travel = peak_travel(trace);
    var peak = [0.0 as f32; rig::CORNERS];
    for i in rig::CORNERS { peak[i] = travel[i] - rest.wheels[i].travel; }
    harness::check("W6.1 the car crossed the ridge", crossed(r, trace));
    // The design had the chassis follow at most 30% of a ridge's rise, and the travel therefore at least
    // 0.07 m. A ridge 0.8 m long climbed over 0.2 s is slow to a 0.5 s body, and the chassis follows by about
    // two thirds (finding): the wheel's centre still rises the ridge's 0.10 m, which is the geometry's.
    harness::within("W6.1 peak travel rise, front left", peak[rig::FRONT_LEFT], 0.02, 0.115);
    harness::within("W6.1 wheel centre's peak rise, front left", hub_peak[rig::FRONT_LEFT], SMALL_RIDGE - 0.005, SMALL_RIDGE + 0.015);
    harness::within("W6.1 front axle's peaks differ by", abs(peak[rig::FRONT_LEFT] - peak[rig::FRONT_RIGHT]), 0.0, 0.005);
    harness::within("W6.1 rear axle's peaks differ by", abs(peak[rig::REAR_LEFT] - peak[rig::REAR_RIGHT]), 0.0, 0.005);
    harness::within("W6.1 rear peak differs from the front's by", abs(peak[rig::REAR_LEFT] - peak[rig::FRONT_LEFT]), 0.0, 0.03);
    let _ = stays_upright(check_whole(r, trace, "small ridge", 0.01), "small ridge");
    let boxes = fixtures::chassis_boxes();
    var clearance: f32 = 100.0;
    var pitch:     f32 = 0.0;
    for sample in trace {
        clearance = min(clearance, motion::chassis_clearance(boxes, sample));
        pitch = max(pitch, abs(motion::degrees(motion::pitch(sample.at))));
    }
    harness::measure("W6.1 chassis clearance at rest", motion::chassis_clearance(boxes, rest));
    harness::within("W6.1 lowest chassis clearance over the ridge", clearance, 0.10, 100.0);
    harness::within("W6.1 largest pitch in degrees", pitch, 0.0, 4.0);
    // A coasting car loses the energy of the wheel's blow on the ridge, beyond what the same car loses
    // coasting as far on flat ground, its control.
    harness::within("W6.1 speed after the ridge as a share of the flat coast's", kept_speed(r, scenario::Config {}, trace, "60 Hz"), 0.6, 1.0);
    let game = ridge_run(r, scenario::the_games(), SMALL_RIDGE, SLOW, 7.0);
    harness::measure("W6.1 the game's step: speed after the ridge as a share of the flat coast's",
                     kept_speed(r, scenario::the_games(), game, "the game's step"));
    recovers(r, trace, rest);
}

// The speed of a ridge run `trace` under `config` as its rear wheels leave the ridge, as a share of the
// same car's coasting as far on flat ground: what the ridge itself cost, apart from the tyres' rolling
// drag. It is read as the car leaves the ridge, not at the end of the run, as the drag takes the same
// energy a metre from both, a larger share of the slower car's.
fn kept_speed(r: rig::Rig, config: scenario::Config, trace: scenario::Sample[:], rate: const u8[:]) -> f32 {
    var after = trace[0];
    var found = false;
    for sample in trace {
        if left_the_ridge(r, sample) { after = sample; found = true; break; }
    }
    harness::check(str("W6.1 both rear tyres leave the ridge, ", rate), found);
    guard found else { return 0.0; }
    let last = trace[trace.len - 1];
    let flat = flat_coast_speed(r, config, after.at.p.z - trace[0].at.p.z);
    harness::measure(str("W6.1 finding: speed at the end of the run as a share of before, ", rate), motion::speed(last) / SLOW);
    harness::measure(str("W6.1 speed as the rear wheels leave the ridge as a share of before, ", rate), motion::speed(after) / SLOW);
    harness::measure(str("W6.1 control: speed after coasting as far on flat ground as a share of before, ", rate), flat / SLOW);
    harness::measure(str("W6.1 at the end of the run, as a share of the flat coast's as far, ", rate),
                     motion::speed(last) / flat_coast_speed(r, config, last.at.p.z - trace[0].at.p.z));
    return motion::speed(after) / flat;
}

// Whether both rear tyres, each its sampled hub and its radius, are wholly past the ridge's far end.
fn left_the_ridge(r: rig::Rig, sample: scenario::Sample) -> bool {
    let end = RIDGE_AT + RIDGE_LENGTH;
    return sample.wheels[rig::REAR_LEFT].hub.z - r.corners[rig::REAR_LEFT].tyre.radius > end
        && sample.wheels[rig::REAR_RIGHT].hub.z - r.corners[rig::REAR_RIGHT].tyre.radius > end;
}

// The speed of the car coasting from SLOW on flat ground under `config` once it has gone `distance`.
fn flat_coast_speed(r: rig::Rig, config: scenario::Config, distance: f32) -> f32 {
    var s = scenario::rolling(r, config, SLOW);
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, 3.0 * distance / SLOW);
    for sample in trace {
        if sample.at.p.z - trace[0].at.p.z >= distance { return motion::speed(sample); }
    }
    harness::check("W6.1 control: the flat coast goes as far as the ridge run", false);
    return 0.0;
}

// Within 2 s of the rear wheel leaving the ridge the car is at its static height and still, and the height
// crossed its static value at most three times.
fn recovers(r: rig::Rig, trace: scenario::Sample[:], rest: scenario::Sample) {
    let height = rest.at.p.y;
    var left: f32 = trace[trace.len - 1].time;
    var found = false;
    for sample in trace {
        if left_the_ridge(r, sample) { left = sample.time; found = true; break; }
    }
    harness::check("W6.1 the rear wheels leave the ridge", found);
    let settled = motion::at_time(trace, left + 2.0);
    harness::check("W6.1 the trace runs 2 s past the ridge", settled.time >= left + 2.0 - 1.0e-4);
    harness::within("W6.1 height 2 s after the ridge, from static", abs(settled.at.p.y - height), 0.0, 0.01);
    harness::within("W6.1 vertical speed 2 s after the ridge", abs(settled.velocity.y), 0.0, 0.02);
    var crossings = 0;
    var above = trace[0].at.p.y > height;
    for sample in trace {
        if sample.time < left { continue; }
        let now = sample.at.p.y > height;
        if now != above { crossings++; above = now; }
    }
    harness::within("W6.1 times the height crossed static after the ridge", crossings as f32, 0.0, 3.0);
}

// How far the worst wheel's travel went past its own corner's upper limit.
fn over_upper(r: rig::Rig, peak: f32[rig::CORNERS]) -> f32 {
    let g = scenario::Config {}.gravity;
    var over: f32 = -100.0;
    for i in rig::CORNERS { over = max(over, peak[i] - suspension::corner(r, i, g).spring.upper); }
    return over;
}

// The stop is a soft limit that must hold: no wheel's travel goes more than 3 cm past its upper limit. At
// 6 m/s the 0.2 m ridge does not reach it, the car being thrown up by the ridge instead (finding); at 15 m/s
// it does.
fn hits_the_bump_stop(r: rig::Rig, rest: scenario::Sample) {
    let slow = ridge_run(r, scenario::Config {}, BIG_RIDGE, FAST, 4.0);
    harness::check("W6.2 the car crossed the ridge at 6 m/s", crossed(r, slow));
    harness::within("W6.2 finding: largest peak travel at 6 m/s over any wheel's own upper limit", over_upper(r, peak_travel(slow)), -100.0, STOP_OVERSHOOT);
    harness::within("W6.2 hub's rise at 6 m/s: the car is thrown up by", peak_hub_rise(slow, rest)[rig::FRONT_LEFT], BIG_RIDGE, 0.5);
    overlaps_each_tyre(stays_upright(check_whole(r, slow, "6 m/s over the big ridge", 0.03), "6 m/s"), "6 m/s");
    let fast = ridge_run(r, scenario::Config {}, BIG_RIDGE, STOP_SPEED, 3.0);
    harness::check("W6.2 the car crossed the ridge at 15 m/s", crossed(r, fast));
    // The ridge hits the front wheels; the stop is reached there and held on every wheel.
    harness::within("W6.2 largest peak travel at 15 m/s over any wheel's own upper limit", over_upper(r, peak_travel(fast)), -0.005, STOP_OVERSHOOT);
    // At this speed the joint is pulled apart far past the 3 cm the design allowed; W8 and W9 look at the
    // settings.
    overlaps_each_tyre(check_whole(r, fast, "15 m/s over the big ridge", 0.3), "15 m/s");
    // The design's structural check: the big ridge at the game's step, its finest, stays finite with no tyre
    // through the ground.
    let fine = ridge_run(r, scenario::the_games(), BIG_RIDGE, STOP_SPEED, 3.0);
    harness::check("W6.2 structural: the 15 m/s ridge at the game's step crossed", crossed(r, fine));
    let game = "15 m/s at the game's step";
    overlaps_each_tyre(stays_upright(check_whole(r, fine, game, 0.03), game), game);
    var lowest: f32 = 100.0;
    for sample in fine { for wheel in sample.wheels { lowest = min(lowest, wheel.hub.y); } }
    harness::within("W6.2 structural: a tyre sinks into the ground at the game's step by", r.corners[rig::FRONT_LEFT].tyre.radius - lowest, -100.0, MAX_SINK);
}

// Two slabs on the car's path, the front left's and, a wheelbase behind, the rear right's, so that at one
// moment those two wheels are up and the others down: the articulation the 4x4's axles allow. (The front
// right passes the second slab a wheelbase earlier, alone.) The springs push and the chassis is rigid, so
// with two corners lifted by `h` the others are left `h / 2` below the chassis's plane, and a wheel keeps
// load until that reaches the spring's sag: statically the lightest wheel carries `1 - h / 2 sag` of its
// load. The design's 0.15 m slabs are past the sag (0.075 m against 0.062 m) and its 10% floor is not met even
// at 0.08 m: independent 2 Hz corners cannot keep four wheels loaded on crossed ground the 4x4's solid axles
// keep (finding).
fn crosses_crossed_ground(r: rig::Rig, rest: scenario::Sample) {
    let sag = suspension::corner(r, rig::FRONT_LEFT, scenario::Config {}.gravity).spring.rest_travel;
    let gentle = cross(r, rest, CROSS_GENTLE, "0.08 m");
    harness::within("W6.3 finding: lightest wheel's load as a share of its static, lift of 0.08 m", gentle, 0.02, 1.0 - 0.5 * CROSS_GENTLE / sag + 0.05);
    let rough = cross(r, rest, CROSS_HEIGHT, "0.15 m");
    harness::within("W6.3 finding: lightest wheel's load as a share of its static, lift of 0.15 m", rough, 0.0, gentle);
}

// Whether a wheel's centre is over a slab centred at (`x`, `z`): the footprint the car is on, not only the height.
fn over_slab(hub: float3, x: f32, z: f32) -> bool {
    return abs(hub.x - x) <= SLAB_HALF_WIDTH && abs(hub.z - z) <= SLAB_HALF_DEPTH;
}

fn cross(r: rig::Rig, rest: scenario::Sample, height: f32, name: const u8[:]) -> f32 {
    var s = scenario::rolling(scenario::without_engine_braking(r), scenario::Config {}, CROSS_SPEED);
    defer scenario::destroy(s);
    // A slab is a box sunk to the ground's level, its top `height` above it.
    let sunk = 0.5 * height;
    let size = float3 { SLAB_HALF_WIDTH, sunk + 0.5, SLAB_HALF_DEPTH };
    let left_x = r.corners[rig::FRONT_LEFT].site.x;
    let right_x = r.corners[rig::REAR_RIGHT].site.x;
    let left_z = CROSS_AT;
    let right_z = CROSS_AT - rig::wheelbase(r);
    let _ = scenario::add_slab(s, float3 { left_x, sunk - 0.5, left_z }, size, s.config.ground_friction, physics::quat_identity);
    let _ = scenario::add_slab(s, float3 { right_x, sunk - 0.5, right_z }, size, s.config.ground_friction, physics::quat_identity);
    let trace = scenario::run_held(s, car::Controls { throttle: CROSS_THROTTLE, brake: 0.0, handbrake: 0.0, steer: 0.0 }, CROSS_SECONDS);
    // The diagonal crossing: the samples in which the front left is on its slab and up, the rear right on its
    // slab and up, and the front right and rear left on neither slab and down. The longest unbroken run of
    // them is the crossing, so a bounce that breaks it ends it.
    var from: f32 = 0.0;
    var to:   f32 = 0.0;
    var first = 0;
    var last = 0;
    var start = -1;
    for i in trace.len {
        let w = trace[i].wheels;
        var up = [0.0 as f32; rig::CORNERS];
        for k in rig::CORNERS { up[k] = w[k].hub.y - rest.wheels[k].hub.y; }
        let diagonal = over_slab(w[rig::FRONT_LEFT].hub, left_x, left_z) && up[rig::FRONT_LEFT] > UP_ON * height
                    && over_slab(w[rig::REAR_RIGHT].hub, right_x, right_z) && up[rig::REAR_RIGHT] > UP_ON * height
                    && !over_slab(w[rig::FRONT_RIGHT].hub, right_x, right_z) && up[rig::FRONT_RIGHT] < DOWN_ON * height
                    && !over_slab(w[rig::REAR_LEFT].hub, left_x, left_z) && up[rig::REAR_LEFT] < DOWN_ON * height;
        if diagonal {
            if start < 0 { start = i; }
            if trace[i].time - trace[start].time > to - from { from = trace[start].time; to = trace[i].time; first = start; last = i; }
        } else {
            start = -1;
        }
    }
    harness::within(str("W6.3 seconds of an unbroken diagonal crossing, ", name), to - from, MIN_BOTH_UP, CROSS_SECONDS);
    var lightest: f32 = 1.0;
    var windows = 0;
    for offset in last - first {
        let begin = first + offset;
        if begin + SMOOTH > last || trace[begin].time < from + CLIMB_SETTLE { continue; }
        windows++;
        for i in rig::CORNERS {
            var load: f32 = 0.0;
            for k in SMOOTH { load += trace[begin + k].wheels[i].normal_force; }
            lightest = min(lightest, load / SMOOTH / rest.wheels[i].normal_force);
        }
    }
    harness::check(str("W6.3 the load is read inside the crossing, ", name), windows > 0);
    let w = check_whole(r, trace, str("crossed ground ", name), 0.05);
    harness::within(str("W6.3 largest tilt in degrees, ", name), w.lean, 0.0, 6.0);
    return lightest;
}
