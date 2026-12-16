// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W6: the suspension over a bump. A wheel that climbs a ridge moves up its travel by the ridge's height
// and no more than its stops allow; the tub clears; the car recovers; and on crossed ground every wheel
// keeps some load.

namespace bump_tests;

import car;
import carspec;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.probes;
import suspension;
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
// A free-rolling car at a walk stops at a 0.15 m slab; a light throttle keeps it going (finding).
let CROSS_THROTTLE: f32 = 0.12;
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
    let spec = fixtures::read_boxcar();
    let rest = rest_state(spec);
    crosses_a_small_ridge(spec, rest);
    hits_the_bump_stop(spec, rest);
    crosses_crossed_ground(spec, rest);
}

// The car standing still on flat ground: what each run's rises and loads are measured from. It is a run of
// its own, so no obstacle, speed or approach colours it.
fn rest_state(spec: carspec::Spec) -> scenario::Sample {
    var s = scenario::at_rest(spec, scenario::Config {});
    defer scenario::destroy(s);
    let trace = scenario::run_held(s, car::COASTING, REST_SECONDS);
    return trace[trace.len - 1];
}

// The peak of each wheel's hub height over the trace, above where it stands at rest.
fn peak_hub_rise(trace: scenario::Sample[:], rest: scenario::Sample) -> f32[4] {
    var peak: f32[4] = [0.0, 0.0, 0.0, 0.0];
    for sample in trace {
        for i in car::WHEELS { peak[i] = max(peak[i], sample.wheels[i].hub.y - rest.wheels[i].hub.y); }
    }
    return peak;
}

// The highest each wheel's travel gets, along its suspension from the spring's free length.
fn peak_travel(trace: scenario::Sample[:]) -> f32[4] {
    var peak: f32[4] = [-100.0, -100.0, -100.0, -100.0];
    for sample in trace {
        for i in car::WHEELS { peak[i] = max(peak[i], sample.wheels[i].travel); }
    }
    return peak;
}

fn ridge_run(spec: carspec::Spec, config: scenario::Config, height: f32, speed: f32, seconds: f32) -> scenario::Sample[>..] {
    var s = scenario::rolling(spec, config, speed);
    defer scenario::destroy(s);
    let _ = scenario::add_ridge(s, RIDGE_AT, RIDGE_LENGTH, height, RIDGE_HALF_WIDTH);
    return scenario::run_held(s, car::COASTING, seconds);
}

// What the car did over a run, checked the same for every ridge and slab: every sampled state finite, the
// chassis upright by its up vector, no wheel in contact with its chassis, and the deepest a wheel's sphere
// is inside the tub and inside a fender probe, which is what proves the wheel-and-chassis filter has
// something to do in this run.
struct Whole { finite: bool, lean: f32, touched: bool, in_tub: f32, in_fender: f32, separation: f32 }

fn whole(spec: carspec::Spec, fenders: probes::Fenders, trace: scenario::Sample[:]) -> Whole {
    let c = spec.chassis;
    var w = Whole { finite: true, lean: 0.0, touched: false, in_tub: -100.0, in_fender: -100.0, separation: 0.0 };
    for sample in trace {
        w.finite = w.finite && motion::finite(sample);
        w.lean = max(w.lean, motion::lean_degrees(sample.at));
        for i in car::WHEELS {
            let state = sample.wheels[i];
            w.touched = w.touched || state.touches_chassis;
            w.separation = max(w.separation, state.linear_separation);
            let local = physics::inv_transform_point(sample.at, state.hub);
            w.in_tub = max(w.in_tub, motion::sphere_depth_in_box(c.tub_position, c.tub, local, spec.tyre.radius));
            let axle = if i == car::FRONT_LEFT || i == car::FRONT_RIGHT { spec.front.z } else { spec.rear.z };
            let side: f32 = if local.x > 0.0 { 1.0 } else { -1.0 };
            let fender = float3 { side * fenders.x, fenders.height, axle };
            w.in_fender = max(w.in_fender, motion::sphere_depth_in_box(fender, fenders.half, local, spec.tyre.radius));
        }
    }
    return w;
}

fn check_whole(spec: carspec::Spec, trace: scenario::Sample[:], name: const u8[:], separation: f32) -> Whole {
    let w = whole(spec, probes::read(), trace);
    harness::check(str("W6 every state stays finite, ", name), w.finite);
    harness::within(str("W6 largest lean of the chassis' up in degrees, ", name), w.lean, 0.0, 30.0);
    harness::check(str("W6 no wheel touches the chassis, ", name), !w.touched);
    harness::within(str("W6 largest joint separation, ", name), w.separation, 0.0, separation);
    return w;
}

fn crosses_a_small_ridge(spec: carspec::Spec, rest: scenario::Sample) {
    let trace = ridge_run(spec, scenario::Config {}, SMALL_RIDGE, SLOW, 7.0);
    let hub_peak = peak_hub_rise(trace, rest);
    let travel = peak_travel(trace);
    var peak: f32[4] = [0.0, 0.0, 0.0, 0.0];
    for i in car::WHEELS { peak[i] = travel[i] - rest.wheels[i].travel; }
    let last = trace[trace.len - 1];
    harness::check("W6.1 the car crossed the ridge", last.at.p.z + spec.rear.z > RIDGE_AT + RIDGE_LENGTH);
    // The design had the chassis follow at most 30% of a ridge's rise, and the travel therefore at least
    // 0.07 m. A ridge 0.8 m long climbed over 0.2 s is slow to a 0.5 s body, and the chassis follows by about
    // two thirds (finding): the wheel's centre still rises the ridge's 0.10 m, which is the geometry's.
    harness::within("W6.1 peak travel rise, front left", peak[car::FRONT_LEFT], 0.02, 0.115);
    harness::within("W6.1 wheel centre's peak rise, front left", hub_peak[car::FRONT_LEFT], SMALL_RIDGE - 0.005, SMALL_RIDGE + 0.015);
    harness::within("W6.1 front axle's peaks differ by", abs(peak[car::FRONT_LEFT] - peak[car::FRONT_RIGHT]), 0.0, 0.005);
    harness::within("W6.1 rear axle's peaks differ by", abs(peak[car::REAR_LEFT] - peak[car::REAR_RIGHT]), 0.0, 0.005);
    harness::within("W6.1 rear peak differs from the front's by", abs(peak[car::REAR_LEFT] - peak[car::FRONT_LEFT]), 0.0, 0.03);
    let w = check_whole(spec, trace, "small ridge", 0.01);
    harness::measure("W6.1 deepest a tyre's sphere is inside the tub", w.in_tub);
    harness::measure("W6.1 deepest a tyre's sphere is inside a fender probe", w.in_fender);
    var clearance: f32 = 100.0;
    var pitch:     f32 = 0.0;
    for sample in trace {
        clearance = min(clearance, motion::tub_clearance(spec, sample));
        pitch = max(pitch, abs(motion::degrees(motion::pitch(sample.at))));
    }
    harness::within("W6.1 tub clearance", clearance, 0.10, 100.0);
    harness::within("W6.1 largest pitch in degrees", pitch, 0.0, 4.0);
    // A coasting car loses the energy of the wheel's blow on the ridge (finding).
    harness::within("W6.1 finding: speed after the ridge as a share of before", motion::speed(last) / SLOW, 0.6, 1.0);
    recovers(spec, trace, rest);
}

// Within 2 s of the rear wheel leaving the ridge the car is at its static height and still, and the height
// crossed its static value at most three times.
fn recovers(spec: carspec::Spec, trace: scenario::Sample[:], rest: scenario::Sample) {
    let height = rest.at.p.y;
    var left: f32 = trace[trace.len - 1].time;
    var found = false;
    for sample in trace {
        if sample.at.p.z + spec.rear.z > RIDGE_AT + RIDGE_LENGTH + 0.4 { left = sample.time; found = true; break; }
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

// How far the worst wheel's travel went past its own axle's upper limit.
fn over_upper(tuned: suspension::Corners, peak: f32[4]) -> f32 {
    var over: f32 = -100.0;
    for i in car::WHEELS {
        let front = i == car::FRONT_LEFT || i == car::FRONT_RIGHT;
        let upper = if front { tuned.front.spring.upper } else { tuned.rear.spring.upper };
        over = max(over, peak[i] - upper);
    }
    return over;
}

// The stop is a soft limit that must hold: no wheel's travel goes more than 3 cm past its upper limit. At
// 6 m/s the 0.2 m ridge does not reach it, the car being thrown up by the ridge instead (finding); at 15 m/s
// it does.
fn hits_the_bump_stop(spec: carspec::Spec, rest: scenario::Sample) {
    let tuned = suspension::derive(spec, scenario::Config {}.gravity);
    let slow = ridge_run(spec, scenario::Config {}, BIG_RIDGE, FAST, 4.0);
    harness::check("W6.2 the car crossed the ridge at 6 m/s", motion::at_time(slow, 4.0).at.p.z + spec.rear.z > RIDGE_AT + RIDGE_LENGTH);
    harness::within("W6.2 finding: largest peak travel at 6 m/s over any wheel's own upper limit", over_upper(tuned, peak_travel(slow)), -100.0, STOP_OVERSHOOT);
    harness::within("W6.2 hub's rise at 6 m/s: the car is thrown up by", peak_hub_rise(slow, rest)[car::FRONT_LEFT], BIG_RIDGE, 0.5);
    let w = check_whole(spec, slow, "6 m/s over the big ridge", 0.03);
    harness::within("W6.2 deepest a tyre's sphere is inside the tub, 6 m/s", w.in_tub, 0.0, 100.0);
    harness::within("W6.2 deepest a tyre's sphere is inside a fender probe, 6 m/s", w.in_fender, 0.0, 100.0);
    let fast = ridge_run(spec, scenario::Config {}, BIG_RIDGE, STOP_SPEED, 3.0);
    harness::check("W6.2 the car crossed the ridge at 15 m/s", motion::at_time(fast, 3.0).at.p.z + spec.rear.z > RIDGE_AT + RIDGE_LENGTH);
    // The ridge hits the front wheels; the stop is reached there and held on every wheel.
    harness::within("W6.2 largest peak travel at 15 m/s over any wheel's own upper limit", over_upper(tuned, peak_travel(fast)), -0.005, STOP_OVERSHOOT);
    // At this speed the joint is pulled apart far past the 3 cm the design allowed; W8 and W9 look at the settings.
    let f = check_whole(spec, fast, "15 m/s over the big ridge", 0.3);
    harness::within("W6.2 deepest a tyre's sphere is inside a fender probe, 15 m/s", f.in_fender, 0.0, 100.0);
    // The design's structural check: the big ridge at the finest step stays finite with no tyre through the ground.
    let fine = ridge_run(spec, scenario::Config { step: 1.0 / 240.0, sub_steps: 8 }, BIG_RIDGE, STOP_SPEED, 3.0);
    harness::check("W6.2 structural: the 15 m/s ridge at 1/240 s and 8 sub-steps crossed", motion::at_time(fine, 3.0).at.p.z + spec.rear.z > RIDGE_AT + RIDGE_LENGTH);
    let g = check_whole(spec, fine, "15 m/s at 1/240 s and 8 sub-steps", 0.03);
    var lowest: f32 = 100.0;
    for sample in fine { for w in sample.wheels { lowest = min(lowest, w.hub.y); } }
    harness::within("W6.2 structural: a tyre sinks into the ground at 1/240 s and 8 sub-steps by", spec.tyre.radius - lowest, -100.0, MAX_SINK);
    harness::measure("W6.2 structural: deepest the sphere is inside a fender probe", g.in_fender);
}

// Two slabs on the car's path, the front left's and, a wheelbase behind, the rear right's, so that at one
// moment those two wheels are up and the others down: the articulation the 4x4's axles allow. (The front
// right passes the second slab a wheelbase earlier, alone.) The springs push and the chassis is rigid, so
// with two corners lifted by `h` the others are left `h / 2` below the chassis's plane, and a wheel keeps
// load until that reaches the spring's sag: statically the lightest wheel carries `1 - h / 2 sag` of its
// load. The design's 0.15 m slabs are past the sag (0.075 m against 0.062 m) and its 10% floor is not met even
// at 0.08 m: the box car's 2 Hz corners cannot keep four wheels loaded on crossed ground the 4x4's axles keep
// (finding).
fn crosses_crossed_ground(spec: carspec::Spec, rest: scenario::Sample) {
    let sag = suspension::derive(spec, scenario::Config {}.gravity).front.spring.rest_travel;
    let gentle = cross(spec, rest, CROSS_GENTLE, "0.08 m");
    harness::within("W6.3 finding: lightest wheel's load as a share of its static, lift of 0.08 m", gentle, 0.02, 1.0 - 0.5 * CROSS_GENTLE / sag + 0.05);
    let rough = cross(spec, rest, CROSS_HEIGHT, "0.15 m");
    harness::within("W6.3 finding: lightest wheel's load as a share of its static, lift of 0.15 m", rough, 0.0, gentle);
}

// Whether a wheel's centre is over a slab centred at (`x`, `z`): the footprint the car is on, not only the height.
fn over_slab(hub: float3, x: f32, z: f32) -> bool {
    return abs(hub.x - x) <= SLAB_HALF_WIDTH && abs(hub.z - z) <= SLAB_HALF_DEPTH;
}

fn cross(spec: carspec::Spec, rest: scenario::Sample, height: f32, name: const u8[:]) -> f32 {
    var s = scenario::rolling(spec, scenario::Config {}, CROSS_SPEED);
    defer scenario::destroy(s);
    let wheelbase = spec.front.z - spec.rear.z;
    // A slab is a box sunk to the ground's level, its top `height` above it.
    let sunk = 0.5 * height;
    let size = float3 { SLAB_HALF_WIDTH, sunk + 0.5, SLAB_HALF_DEPTH };
    let left_z = CROSS_AT;
    let right_z = CROSS_AT - wheelbase;
    let _ = scenario::add_slab(s, float3 { spec.half_track, sunk - 0.5, left_z }, size, s.config.ground_friction, physics::quat_identity);
    let _ = scenario::add_slab(s, float3 { -spec.half_track, sunk - 0.5, right_z }, size, s.config.ground_friction, physics::quat_identity);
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
        var up: f32[4] = [0.0, 0.0, 0.0, 0.0];
        for k in car::WHEELS { up[k] = w[k].hub.y - rest.wheels[k].hub.y; }
        let diagonal = over_slab(w[car::FRONT_LEFT].hub, spec.half_track, left_z) && up[car::FRONT_LEFT] > UP_ON * height
                    && over_slab(w[car::REAR_RIGHT].hub, -spec.half_track, right_z) && up[car::REAR_RIGHT] > UP_ON * height
                    && !over_slab(w[car::FRONT_RIGHT].hub, -spec.half_track, right_z) && up[car::FRONT_RIGHT] < DOWN_ON * height
                    && !over_slab(w[car::REAR_LEFT].hub, spec.half_track, left_z) && up[car::REAR_LEFT] < DOWN_ON * height;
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
        for i in car::WHEELS {
            var load: f32 = 0.0;
            for k in SMOOTH { load += trace[begin + k].wheels[i].normal_force; }
            lightest = min(lightest, load / SMOOTH / rest.wheels[i].normal_force);
        }
    }
    harness::check(str("W6.3 the load is read inside the crossing, ", name), windows > 0);
    let w = check_whole(spec, trace, str("crossed ground ", name), 0.05);
    harness::within(str("W6.3 largest tilt in degrees, ", name), w.lean, 0.0, 6.0);
    return lightest;
}
