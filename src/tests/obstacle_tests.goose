// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W11: obstacles thinner than a step's travel. At 25 m/s a 1/240 s sub-step is 0.10 m, twice a 0.05 m wall,
// so the car stays on the near side only if continuous collision catches it.

namespace obstacle_tests;

import car;
import carspec;
import math;
import physics;
import tests.fixtures;
import tests.harness;
import tests.motion;
import tests.scenario;
import vec;
import wheel;

let WALL_SPEED:   f32 = 25.0;
let WALL_AT:      f32 = 20.0;
let WALL_HALF:    f32 = 0.025;
let STRIP_HEIGHT: f32 = 0.02;
let STEP_SPEED:   f32 = 8.0;
let STEP_HEIGHT:  f32 = 0.25;
let STEP_DEPTH:   f32 = 2.0;
let SECONDS:      f32 = 4.0;

fn run() {
    let spec = fixtures::read_boxcar();
    hits_a_wall(spec, true);
    hits_a_wall(spec, false);
    crosses_a_strip(spec);
    meets_a_step(spec, true);
    meets_a_step(spec, false);
}

// How far a sphere's surface is inside an axis-aligned box: positive when the centre is within a radius.
fn depth_in(box_centre: float3, half: float3, point: float3, radius: f32) -> f32 {
    let off = float3 { abs(point.x - box_centre.x) - half.x, abs(point.y - box_centre.y) - half.y, abs(point.z - box_centre.z) - half.z };
    let outside = length(float3 { max(off.x, 0.0), max(off.y, 0.0), max(off.z, 0.0) });
    let inside = min(max(off.x, max(off.y, off.z)), 0.0);
    return radius - (outside + inside);
}

fn config_of(continuous: bool) -> scenario::Config {
    return scenario::Config { continuous: continuous };
}

fn hits_a_wall(spec: carspec::Spec, continuous: bool) {
    let name = str("W11.1 wall 0.05 m thick at ", WALL_SPEED, " m/s, continuous ", continuous, ": ");
    var s = scenario::rolling(spec, config_of(continuous), WALL_SPEED);
    defer scenario::destroy(s);
    scenario::add_slab(s, float3 { 0.0, 1.5, WALL_AT }, float3 { 5.0, 1.5, WALL_HALF }, 1.0, physics::Quat { 0.0, 0.0, 0.0, 1.0 });
    let trace = scenario::run_held(s, car::COASTING, SECONDS);
    var furthest: f32 = -100.0;
    var finite = true;
    for sample in trace {
        finite = finite && motion::finite(sample);
        furthest = max(furthest, sample.at.p.z);
        for w in sample.wheels { furthest = max(furthest, w.hub.z); }
    }
    let last = trace[trace.len - 1];
    harness::check(str(name, "every state stays finite"), finite);
    harness::measure(str(name, "furthest body past the wall's far face"), furthest - (WALL_AT + WALL_HALF));
    harness::measure(str(name, "forward speed after"), last.velocity.z);
    if continuous {
        harness::within(str(name, "furthest body past the wall's far face"), furthest - (WALL_AT + WALL_HALF), -100.0, 0.0);
        harness::within(str(name, "forward speed after"), last.velocity.z, -100.0, 5.0);
    }
}

fn crosses_a_strip(spec: carspec::Spec) {
    let name = str("W11.2 strip ", STRIP_HEIGHT, " m high at ", WALL_SPEED, " m/s: ");
    var s = scenario::rolling(spec, config_of(true), WALL_SPEED);
    defer scenario::destroy(s);
    scenario::add_slab(s, float3 { 0.0, 0.5 * STRIP_HEIGHT, WALL_AT }, float3 { 5.0, 0.5 * STRIP_HEIGHT, 0.05 }, 1.0, physics::Quat { 0.0, 0.0, 0.0, 1.0 });
    let trace = scenario::run_held(s, car::COASTING, SECONDS);
    var finite = true;
    for sample in trace { finite = finite && motion::finite(sample); }
    let last = trace[trace.len - 1];
    harness::check(str(name, "every state stays finite"), finite);
    harness::within(str(name, "past the strip"), last.at.p.z, WALL_AT + 1.0, 1000.0);
    harness::within(str(name, "forward speed after, as a share"), last.velocity.z / WALL_SPEED, 0.8, 1.05);
}

fn meets_a_step(spec: carspec::Spec, continuous: bool) {
    let name = str("W11.3 step ", STEP_HEIGHT, " m at ", STEP_SPEED, " m/s, continuous ", continuous, ": ");
    var s = scenario::rolling(spec, config_of(continuous), STEP_SPEED);
    defer scenario::destroy(s);
    let centre = float3 { 0.0, 0.5 * STEP_HEIGHT, WALL_AT + STEP_DEPTH };
    let half = float3 { 5.0, 0.5 * STEP_HEIGHT, STEP_DEPTH };
    scenario::add_slab(s, centre, half, 1.0, physics::Quat { 0.0, 0.0, 0.0, 1.0 });
    let trace = scenario::run_held(s, car::COASTING, SECONDS);
    var finite = true;
    var inside: f32 = -100.0;
    for sample in trace {
        finite = finite && motion::finite(sample);
        for w in sample.wheels { inside = max(inside, depth_in(centre, half, w.hub, spec.tyre.radius)); }
    }
    let last = trace[trace.len - 1];
    harness::check(str(name, "every state stays finite"), finite);
    if continuous {
        harness::within(str(name, "deepest a tyre sinks into the step"), inside, -100.0, 0.05);
    } else {
        harness::measure(str(name, "deepest a tyre sinks into the step"), inside);
    }
    harness::measure(str(name, "chassis height at the end"), last.at.p.y);
    harness::measure(str(name, "chassis z at the end"), last.at.p.z);
}
