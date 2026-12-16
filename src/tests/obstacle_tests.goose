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
import tests.probes;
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
// A car standing at a step points within this of the way it came, in degrees.
let HEADING_TOLERANCE: f32 = 15.0;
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

// The furthest forward a box reaches, over its eight corners as the chassis' transform turns them.
fn box_front(at: physics::Transform, centre: float3, half: float3) -> f32 {
    var out: f32 = -100.0;
    let signs: f32[2] = [-1.0, 1.0];
    for sx in signs {
        for sy in signs {
            for sz in signs {
                let corner = physics::transform_point(at, centre + float3 { sx * half.x, sy * half.y, sz * half.z });
                out = max(out, corner.z);
            }
        }
    }
    return out;
}

// The furthest forward the probes attached to the chassis reach.
fn probes_front(spec: carspec::Spec, fenders: probes::Fenders, sample: scenario::Sample) -> f32 {
    var out: f32 = -100.0;
    let sides: f32[2] = [1.0, -1.0];
    for z in [spec.front.z, spec.rear.z] {
        for side in sides {
            out = max(out, box_front(sample.at, float3 { side * fenders.x, fenders.height, z }, fenders.half));
        }
    }
    return out;
}

// The furthest forward the chassis' own shapes reach: the tub and every probe attached to it.
fn chassis_front(spec: carspec::Spec, fenders: probes::Fenders, sample: scenario::Sample) -> f32 {
    return max(box_front(sample.at, spec.chassis.tub_position, spec.chassis.tub), probes_front(spec, fenders, sample));
}

// The furthest forward a tyre reaches: a sphere, so its centre and its radius.
fn tyre_front(spec: carspec::Spec, sample: scenario::Sample) -> f32 {
    var out: f32 = -100.0;
    for w in sample.wheels { out = max(out, w.hub.z + spec.tyre.radius); }
    return out;
}

// How far the chassis and the tyres have reached, over a trace and at its end.
struct Reach { probes_max: f32, chassis_max: f32, tyre_max: f32, chassis_end: f32, tyre_end: f32 }

fn reach_of(spec: carspec::Spec, trace: scenario::Sample[:]) -> Reach {
    let fenders = probes::read();
    var r = Reach { probes_max: -100.0, chassis_max: -100.0, tyre_max: -100.0, chassis_end: 0.0, tyre_end: 0.0 };
    for sample in trace {
        r.chassis_max = max(r.chassis_max, chassis_front(spec, fenders, sample));
        r.probes_max = max(r.probes_max, probes_front(spec, fenders, sample));
        r.tyre_max = max(r.tyre_max, tyre_front(spec, sample));
    }
    let last = trace[trace.len - 1];
    r.chassis_end = chassis_front(spec, fenders, last);
    r.tyre_end = tyre_front(spec, last);
    return r;
}

fn hits_a_wall(spec: carspec::Spec, continuous: bool) {
    let name = str("W11.1 wall 0.05 m thick at ", WALL_SPEED, " m/s, continuous ", continuous, ": ");
    var s = scenario::rolling(spec, config_of(continuous), WALL_SPEED);
    defer scenario::destroy(s);
    let wall = scenario::add_slab(s, float3 { 0.0, 1.5, WALL_AT }, float3 { 5.0, 1.5, WALL_HALF }, 1.0, physics::quat_identity);
    let run = drive(s, wall, SECONDS);
    let trace = run.trace;
    let last = trace[trace.len - 1];
    let reach = reach_of(spec, trace);
    let near = WALL_AT - WALL_HALF;
    let far = WALL_AT + WALL_HALF;
    harness::check(str(name, "every state stays finite"), motion::all_finite(trace));
    harness::check(str(name, "the car reaches the wall and presses on it"), run.pressed);
    harness::measure(str(name, "chassis' furthest reach past the wall's near face"), reach.chassis_max - near);
    harness::measure(str(name, "probes' furthest reach past the wall's near face"), reach.probes_max - near);
    harness::measure(str(name, "tyres' furthest reach past the wall's near face"), reach.tyre_max - near);
    harness::measure(str(name, "chassis' reach past the near face at the end"), reach.chassis_end - near);
    harness::measure(str(name, "tyres' reach past the near face at the end"), reach.tyre_end - near);
    harness::measure(str(name, "forward speed after"), last.velocity.z);
    if continuous {
        // Stopped by the wall: neither the chassis nor a tyre gets past its far face, both did reach it,
        // and they rest short of it, slow over the ground.
        harness::within(str(name, "chassis' furthest reach past the far face"), reach.chassis_max - far, -100.0, 0.0);
        harness::within(str(name, "tyres' furthest reach past the far face"), reach.tyre_max - far, -100.0, 0.0);
        harness::within(str(name, "tyres' furthest reach, short of the near face"), reach.tyre_max - near, -0.1, 0.05);
        harness::within(str(name, "tyres' reach past the near face at the end"), reach.tyre_end - near, -1.0, 0.05);
        harness::within(str(name, "ground speed at the end"), motion::ground_speed(last), 0.0, 5.0);
    } else {
        // The control (finding): without continuous collision a part of the car reaches past the far face.
        harness::within(str(name, "finding: tyres' furthest reach past the far face"), reach.tyre_max - far, -100.0, 0.5);
        harness::within(str(name, "finding: chassis' furthest reach past the far face"), reach.chassis_max - far, -100.0, 0.5);
        harness::check(str(name, "finding: something went through the wall"), reach.tyre_max > far || reach.chassis_max > far);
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
    // The ways it can end, from each wheel's own position and the axle it is on. A wheel is on top when its
    // centre is above the step's top and inside its lateral and far-edge bounds. Climbed: all four are. Hung:
    // the front axle's two are, the rear axle's two are short of the face, and the car stands, pointing the
    // way it came. Arrested: none is on top, the chassis' front stands within STAND_OFF of the face, pointing
    // the way it came. A car that bounced away or lies sideways is none of them.
    let top = STEP_HEIGHT + 0.9 * spec.tyre.radius;
    var on_top: bool[4] = [false, false, false, false];
    for i in car::WHEELS {
        let hub = last.wheels[i].hub;
        on_top[i] = hub.y > top && abs(hub.x) < half.x && hub.z > WALL_AT && hub.z < WALL_AT + 2.0 * STEP_DEPTH;
    }
    let front = chassis_front(spec, probes::read(), last) - WALL_AT;
    let facing = abs(motion::degrees(motion::heading(last.at))) < HEADING_TOLERANCE;
    let standing = motion::ground_speed(last) < 0.5 && facing;
    let climbed = on_top[car::FRONT_LEFT] && on_top[car::FRONT_RIGHT] && on_top[car::REAR_LEFT] && on_top[car::REAR_RIGHT];
    let hung = on_top[car::FRONT_LEFT] && on_top[car::FRONT_RIGHT] && last.wheels[car::REAR_LEFT].hub.z < WALL_AT
            && last.wheels[car::REAR_RIGHT].hub.z < WALL_AT && !on_top[car::REAR_LEFT] && !on_top[car::REAR_RIGHT] && standing;
    let arrested = !on_top[car::FRONT_LEFT] && !on_top[car::FRONT_RIGHT] && !on_top[car::REAR_LEFT] && !on_top[car::REAR_RIGHT]
                && front > -STAND_OFF && front < 0.1 && standing;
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
