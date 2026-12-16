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
let STEP_DEPTH:   f32 = 20.0;
let SECONDS:      f32 = 4.0;
// A car arrested at a step stands within this of its face.
let STAND_OFF: f32 = 0.5;
// A slow climb takes longer than a crossing.
let STEP_SECONDS: f32 = 10.0;

fn run() {
    let spec = fixtures::read_boxcar();
    hits_a_wall(spec, true);
    hits_a_wall(spec, false);
    crosses_a_strip(spec);
    meets_a_step(spec, true);
    meets_a_step(spec, false);
}

fn config_of(continuous: bool) -> scenario::Config {
    return scenario::Config { continuous: continuous };
}

// Whether `obstacle` is being pressed on by anything right now: a contact event, not a nearness.
fn pressed_on(obstacle: physics::Body) -> bool {
    for m in physics::contacts(obstacle) {
        for i in m.point_count {
            if m.points[i].normal_impulse > 0.0 { return true; }
        }
    }
    return false;
}

// A run with `obstacle` in the world, the controls held, and whether the obstacle was pressed on at any step.
struct Run { pressed: bool, trace: scenario::Sample[>..] }

fn drive(s: scenario::Scenario&, obstacle: physics::Body, seconds: f32) -> Run {
    var run = Run { pressed: false, trace: [] };
    run.trace.push(scenario::sample(s));
    for _ in (seconds / s.config.step + 0.5) as i64 {
        scenario::step(s, car::COASTING);
        run.trace.push(scenario::sample(s));
        run.pressed = run.pressed || pressed_on(obstacle);
    }
    return run;
}

// The furthest forward any part of the car reaches: a tyre's front, or the front of the tub, which is
// turned by the car's pitch.
fn furthest(spec: carspec::Spec, sample: scenario::Sample) -> f32 {
    let c = spec.chassis;
    var out: f32 = -100.0;
    for w in sample.wheels { out = max(out, w.hub.z + spec.tyre.radius); }
    let corner = physics::transform_point(sample.at, float3 { 0.0, c.tub_position.y, c.tub_position.z + c.tub.z });
    return max(out, corner.z);
}

fn furthest_over(spec: carspec::Spec, trace: scenario::Sample[:]) -> f32 {
    var out: f32 = -100.0;
    for sample in trace { out = max(out, furthest(spec, sample)); }
    return out;
}

fn hits_a_wall(spec: carspec::Spec, continuous: bool) {
    let name = str("W11.1 wall 0.05 m thick at ", WALL_SPEED, " m/s, continuous ", continuous, ": ");
    var s = scenario::rolling(spec, config_of(continuous), WALL_SPEED);
    defer scenario::destroy(s);
    let wall = scenario::add_slab(s, float3 { 0.0, 1.5, WALL_AT }, float3 { 5.0, 1.5, WALL_HALF }, 1.0, physics::quat_identity);
    let run = drive(s, wall, SECONDS);
    let trace = run.trace;
    let past = furthest_over(spec, trace) - (WALL_AT + WALL_HALF);
    let last = trace[trace.len - 1];
    // Whatever the front of the car, tyre or tub, reaches is measured against the wall's faces.
    let rests_against = furthest(spec, last) - (WALL_AT - WALL_HALF);
    harness::check(str(name, "every state stays finite"), motion::all_finite(trace));
    harness::check(str(name, "the car reaches the wall and presses on it"), run.pressed);
    harness::measure(str(name, "furthest body past the wall's far face"), past);
    harness::measure(str(name, "forward speed after"), last.velocity.z);
    harness::measure(str(name, "front of the car past the wall's near face at the end"), rests_against);
    if continuous {
        // Stopped by the wall: the car's front reaches it and goes no further, and rests against it, slow
        // over the ground.
        harness::within(str(name, "furthest body past the wall's far face"), past, -100.0, 0.0);
        harness::within(str(name, "front of the car past the wall's near face at the end"), rests_against, -1.0, 0.3);
        harness::within(str(name, "ground speed at the end"), motion::ground_speed(last), 0.0, 5.0);
    } else {
        // The control: without continuous collision the tyres sink through the wall and are pushed back out
        // (finding): a front reaches past the far face, and the car ends well off the wall.
        harness::within(str(name, "finding: furthest body past the wall's far face"), past, 0.05, 0.5);
    }
}

fn crosses_a_strip(spec: carspec::Spec) {
    let name = str("W11.2 strip ", STRIP_HEIGHT, " m high at ", WALL_SPEED, " m/s: ");
    var s = scenario::rolling(spec, config_of(true), WALL_SPEED);
    defer scenario::destroy(s);
    let strip = scenario::add_slab(s, float3 { 0.0, 0.5 * STRIP_HEIGHT, WALL_AT }, float3 { 5.0, 0.5 * STRIP_HEIGHT, 0.05 }, 1.0, physics::quat_identity);
    let run = drive(s, strip, SECONDS);
    let last = run.trace[run.trace.len - 1];
    harness::check(str(name, "every state stays finite"), motion::all_finite(run.trace));
    harness::check(str(name, "the tyres press on the strip"), run.pressed);
    harness::within(str(name, "the rear wheels are past the strip"), last.wheels[car::REAR_LEFT].hub.z, WALL_AT + 1.0, 1000.0);
    harness::within(str(name, "forward speed after, as a share"), last.velocity.z / WALL_SPEED, 0.8, 1.05);
    harness::within(str(name, "lean of the chassis' up at the end, degrees"), motion::lean_degrees(last.at), 0.0, 10.0);
}

fn meets_a_step(spec: carspec::Spec, continuous: bool) {
    let name = str("W11.3 step ", STEP_HEIGHT, " m at ", STEP_SPEED, " m/s, continuous ", continuous, ": ");
    var s = scenario::rolling(spec, config_of(continuous), STEP_SPEED);
    defer scenario::destroy(s);
    let centre = float3 { 0.0, 0.5 * STEP_HEIGHT, WALL_AT + STEP_DEPTH };
    let half = float3 { 5.0, 0.5 * STEP_HEIGHT, STEP_DEPTH };
    let step = scenario::add_slab(s, centre, half, 1.0, physics::quat_identity);
    let run = drive(s, step, STEP_SECONDS);
    var inside: f32 = -100.0;
    for sample in run.trace {
        for w in sample.wheels { inside = max(inside, motion::sphere_depth_in_box(centre, half, w.hub, spec.tyre.radius)); }
    }
    let last = run.trace[run.trace.len - 1];
    // The ways it can end, each from where the wheels are: climbed (every wheel's centre over the step's top, past
    // its face); hung (the front axle up on it, the rear wheels still short of it, standing); arrested (no
    // wheel up, the car's front standing within a tyre of the face). A car that bounced away or turned
    // sideways is none of them.
    let top = STEP_HEIGHT + 0.9 * spec.tyre.radius;
    var up = 0;
    var short = 0;
    for w in last.wheels {
        if w.hub.y > top && w.hub.z > WALL_AT { up++; }
        if w.hub.z < WALL_AT { short++; }
    }
    let front = furthest(spec, last) - WALL_AT;
    let standing = motion::ground_speed(last) < 0.5;
    let climbed = up == 4;
    let hung = up == 2 && short == 2 && last.wheels[car::FRONT_LEFT].hub.y > top && last.wheels[car::FRONT_RIGHT].hub.y > top && standing;
    let arrested = up == 0 && front > -STAND_OFF && front < 0.1 && standing;
    harness::check(str(name, "every state stays finite"), motion::all_finite(run.trace));
    harness::check(str(name, "the car reaches the step and presses on it"), run.pressed);
    harness::check(str(name, "the car climbs it, hangs on it or stands against it"), climbed || hung || arrested);
    harness::measure(str(name, "climbed, hung, arrested"), (if climbed { 100.0 } else { 0.0 }) + (if hung { 10.0 } else { 0.0 }) + (if arrested { 1.0 } else { 0.0 }));
    harness::measure(str(name, "ground speed at the end"), motion::ground_speed(last));
    harness::measure(str(name, "front of the car past the step's face at the end"), front);
    harness::within(str(name, "lean of the chassis' up at the end, degrees"), motion::lean_degrees(last.at), 0.0, 30.0);
    if continuous {
        harness::within(str(name, "deepest a tyre sinks into the step"), inside, -100.0, 0.05);
    } else {
        // Finding: the design's 0.05 m is not met without continuous collision.
        harness::within(str(name, "finding, design's 0.05 m not met: deepest a tyre sinks into the step"), inside, -100.0, 0.12);
    }
}
