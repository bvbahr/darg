// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W11: obstacles thinner than a step's travel. At 25 m/s a 1/240 s sub-step is 0.10 m, twice a 0.05 m wall,
// so the car stays on the near side only if continuous collision catches it.

namespace obstacle_tests;

import car;
import mass;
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

let WALL_SPEED:   f32 = 25.0;
let WALL_AT:      f32 = 20.0;
let WALL_HALF:    f32 = 0.025;
let STRIP_HEIGHT: f32 = 0.02;
let STEP_SPEED:   f32 = 8.0;
let STEP_HEIGHT:  f32 = 0.25;
let STEP_DEPTH:   f32 = 20.0;
let SECONDS:      f32 = 4.0;
// How far a car's tyres, thrown back by a wall, may roll back from its face, in metres.
let TYRE_REBOUND_ROLL: f32 = 1.5;
// A car standing at a step points within this of the way it came, in degrees.
let HEADING_TOLERANCE: f32 = 15.0;
// A car arrested at a step stands within this of its face.
let STAND_OFF: f32 = 0.5;
// The most of its approach speed a step may throw the car back at.
let MAX_REBOUND: f32 = 0.15;
// A slow climb takes longer than a crossing, and a car thrown back off the step coasts for several seconds
// (about 6.4 s at MAX_REBOUND under rolling drag) before it rests: the run lasts long enough to see it
// settle.
let STEP_SECONDS: f32 = 14.0;
// A car at rest after the step is slower over the ground than this, in m/s, for all of SETTLE_SECONDS.
let SETTLED_SPEED:  f32 = 0.05;
let SETTLE_SECONDS: f32 = 1.0;
// How far past a wall's far face, in metres, the chassis must reach for the non-continuous control to show
// it went through.
let TUNNELLED: f32 = 0.1;

fn run() {
    let r = fixtures::the_4x4();
    hits_a_wall(r, true);
    hits_a_wall(r, false);
    // The strip's speed is held at the game's step; at 60 Hz the tyres' sink costs more of it (W2.5), measured.
    harness::measure("W11.2 strip at 60 Hz: forward speed after, as a share", crosses_a_strip(r, scenario::Config {}, "60 Hz"));
    harness::within("W11.2 strip at the game's step: forward speed after, as a share",
                    crosses_a_strip(r, scenario::the_games(), "the game's step"), 0.8, 1.05);
    meets_a_step(r, true);
    meets_a_step(r, false);
}

fn config_of(continuous: bool) -> scenario::Config {
    return scenario::Config { continuous: continuous };
}

// Whether `obstacle` was pressed on by anything in the last step: a contact impulse, not a nearness. The
// impulse is the step's whole, as a car stopped by a continuous hit may be pressed in an early sub-step only.
fn pressed_on(obstacle: physics::Body) -> bool {
    for m in physics::contacts(obstacle) {
        for i in m.point_count {
            if m.points[i].total_normal_impulse > 0.0 { return true; }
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

// The furthest forward a tyre reaches: a sphere, so its centre and its radius.
fn tyre_front(r: rig::Rig, sample: scenario::Sample) -> f32 {
    var out: f32 = -100.0;
    for w, i in sample.wheels { out = max(out, w.hub.z + r.corners[i].tyre.radius); }
    return out;
}

// How far the chassis's boxes and the tyres have reached, over a trace and at its end.
struct Reach { chassis_max: f32, tyre_max: f32, chassis_end: f32, tyre_end: f32 }

fn reach_of(r: rig::Rig, trace: scenario::Sample[:]) -> Reach {
    let boxes = fixtures::chassis_boxes();
    var out = Reach { chassis_max: -100.0, tyre_max: -100.0, chassis_end: 0.0, tyre_end: 0.0 };
    for sample in trace {
        out.chassis_max = max(out.chassis_max, motion::chassis_front(boxes, sample));
        out.tyre_max = max(out.tyre_max, tyre_front(r, sample));
    }
    let last = trace[trace.len - 1];
    out.chassis_end = motion::chassis_front(boxes, last);
    out.tyre_end = tyre_front(r, last);
    return out;
}

fn hits_a_wall(r: rig::Rig, continuous: bool) {
    let name = str("W11.1 wall 0.05 m thick at ", WALL_SPEED, " m/s, continuous ", continuous, ": ");
    // The air takes 0.3 m/s off the 25 m/s run-up, which moves the tyres' closest approach to the wall's face
    // by 0.1 m (-0.026 m with none, -0.126 m with it) though the wall is stopped either way; the test is of
    // the collision, so the wall is met in still air.
    var s = scenario::rolling(scenario::without_engine_braking(scenario::without_air(r)), config_of(continuous), WALL_SPEED);
    defer scenario::destroy(s);
    let wall = scenario::add_slab(s, float3 { 0.0, 1.5, WALL_AT }, float3 { 5.0, 1.5, WALL_HALF }, 1.0, physics::quat_identity);
    let run = drive(s, wall, SECONDS);
    let trace = run.trace;
    let last = trace[trace.len - 1];
    let reach = reach_of(r, trace);
    let near = WALL_AT - WALL_HALF;
    let far = WALL_AT + WALL_HALF;
    harness::check(str(name, "every state stays finite"), motion::all_finite(trace));
    harness::check(str(name, "the car reaches the wall and presses on it"), run.pressed);
    harness::measure(str(name, "chassis' furthest reach past the wall's near face"), reach.chassis_max - near);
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
        // The car is thrown back at about 0.5 m/s and rolls on against its rolling resistance (0.14 m/s²), about a
        // metre. The tyres' bound is wider than the chassis's: the tyres' front ends -1.16 m from the face and the
        // chassis's -0.78 m, and the wall still stops both.
        harness::within(str(name, "tyres' reach past the near face at the end"), reach.tyre_end - near, -TYRE_REBOUND_ROLL, 0.05);
        harness::within(str(name, "chassis' reach past the near face at the end"), reach.chassis_end - near, -1.0, 0.05);
        harness::within(str(name, "ground speed at the end"), motion::ground_speed(last), 0.0, 5.0);
    } else {
        // The control: without continuous collision the chassis goes through the wall at 60 Hz, by more than
        // TUNNELLED. The tyres' own reach is measured, not bounded: whether the front tyres, thrown aside by the
        // chassis's hit, get through too is chaotic at a hit no continuous collision resolves, and is no claim of the control.
        let past = reach.chassis_max - far;
        harness::measure(str(name, "control: chassis' furthest reach past the far face"), past);
        harness::check(str(name, "control: the chassis passes the far face by more than ", TUNNELLED, " m"), past > TUNNELLED);
        harness::within(str(name, "control: chassis' furthest reach past the far face, within reason"), past, TUNNELLED, 100.0);
        harness::measure(str(name, "control: tyres' furthest reach past the far face"), reach.tyre_max - far);
    }
}

// The strip crossed under `config`, and the forward speed after it as a share of before.
fn crosses_a_strip(r: rig::Rig, config: scenario::Config, rate: const u8[:]) -> f32 {
    let name = str("W11.2 strip ", STRIP_HEIGHT, " m high at ", WALL_SPEED, " m/s, ", rate, ": ");
    var s = scenario::rolling(r, config, WALL_SPEED);
    defer scenario::destroy(s);
    let strip = scenario::add_slab(s, float3 { 0.0, 0.5 * STRIP_HEIGHT, WALL_AT }, float3 { 5.0, 0.5 * STRIP_HEIGHT, 0.05 }, 1.0, physics::quat_identity);
    let run = drive(s, strip, SECONDS);
    let last = run.trace[run.trace.len - 1];
    harness::check(str(name, "every state stays finite"), motion::all_finite(run.trace));
    harness::check(str(name, "the tyres press on the strip"), run.pressed);
    harness::within(str(name, "the rear wheels are past the strip"), last.wheels[rig::REAR_LEFT].hub.z, WALL_AT + 1.0, 1000.0);
    // How much of what is lost the tyres' rolling drag would take over the run on flat ground (finding).
    let rolled = last.velocity.z + theory::rolling_drag(r, s.config.gravity) / theory::effective_mass(r) * last.time;
    harness::measure(str(name, "finding: forward speed after, rolling drag put back, as a share"), rolled / WALL_SPEED);
    harness::within(str(name, "lean of the chassis' up at the end, degrees"), motion::lean_degrees(last.at), 0.0, 10.0);
    return last.velocity.z / WALL_SPEED;
}

fn meets_a_step(r: rig::Rig, continuous: bool) {
    let name = str("W11.3 step ", STEP_HEIGHT, " m at ", STEP_SPEED, " m/s, continuous ", continuous, ": ");
    var s = scenario::rolling(r, config_of(continuous), STEP_SPEED);
    defer scenario::destroy(s);
    let centre = float3 { 0.0, 0.5 * STEP_HEIGHT, WALL_AT + STEP_DEPTH };
    let half = float3 { 5.0, 0.5 * STEP_HEIGHT, STEP_DEPTH };
    let step = scenario::add_slab(s, centre, half, 1.0, physics::quat_identity);
    let run = drive(s, step, STEP_SECONDS);
    var inside: f32 = -100.0;
    for sample in run.trace {
        for w, i in sample.wheels { inside = max(inside, motion::sphere_depth_in_box(centre, half, w.hub, r.corners[i].tyre.radius)); }
    }
    let last = run.trace[run.trace.len - 1];
    // The ways it can end, from each wheel's own position and the axle it is on. A wheel is on top when its
    // centre is above the step's top and inside its lateral and far-edge bounds. Climbed: all four are. Hung:
    // the front axle's two are and the rear axle's two are short of the face. Arrested: none is on top and the
    // chassis' front stands within STAND_OFF of the face. Rebounded: none is on top and the car stands further
    // back. On every path the step threw the car back at most MAX_REBOUND of the speed it came at, the car
    // rolled back from its furthest forward at most what a rebound at MAX_REBOUND coasts under rolling drag,
    // and it has settled at rest pointing the way it came. A car thrown back harder, rolled further, still
    // moving or lying sideways is none of them.
    var on_top = [false; rig::CORNERS];
    for i in rig::CORNERS {
        let hub = last.wheels[i].hub;
        let top = STEP_HEIGHT + 0.9 * r.corners[i].tyre.radius;
        on_top[i] = hub.y > top && abs(hub.x) < half.x && hub.z > WALL_AT && hub.z < WALL_AT + 2.0 * STEP_DEPTH;
    }
    let front = motion::chassis_front(fixtures::chassis_boxes(), last) - WALL_AT;
    let facing = abs(motion::degrees(motion::heading(last.at))) < HEADING_TOLERANCE;
    let settle = settle_speed(run.trace);
    var rebound: f32 = 0.0;
    for sample in run.trace { rebound = max(rebound, -sample.velocity.z); }
    let rolled_back = peak_rollback(run.trace);
    let rollback = rollback_bound(r, s.config.gravity);
    let standing = settle < SETTLED_SPEED && facing && rebound <= MAX_REBOUND * STEP_SPEED && rolled_back <= rollback;
    let climbed = on_top[rig::FRONT_LEFT] && on_top[rig::FRONT_RIGHT] && on_top[rig::REAR_LEFT] && on_top[rig::REAR_RIGHT] && standing;
    let hung = on_top[rig::FRONT_LEFT] && on_top[rig::FRONT_RIGHT] && last.wheels[rig::REAR_LEFT].hub.z < WALL_AT
            && last.wheels[rig::REAR_RIGHT].hub.z < WALL_AT && !on_top[rig::REAR_LEFT] && !on_top[rig::REAR_RIGHT] && standing;
    let none_on_top = !on_top[rig::FRONT_LEFT] && !on_top[rig::FRONT_RIGHT] && !on_top[rig::REAR_LEFT] && !on_top[rig::REAR_RIGHT];
    let arrested = none_on_top && front > -STAND_OFF && front < 0.1 && standing;
    let rebounded = none_on_top && front < 0.1 && standing;
    harness::check(str(name, "every state stays finite"), motion::all_finite(run.trace));
    harness::check(str(name, "the car reaches the step and presses on it"), run.pressed);
    harness::check(str(name, "the car climbs it, hangs on it, stands against it or rebounds within bounds"),
                   climbed || hung || arrested || rebounded);
    harness::measure(str(name, "climbed, hung, arrested, rebounded"),
                     (if climbed { 1000.0 } else { 0.0 }) + (if hung { 100.0 } else { 0.0 }) + (if arrested { 10.0 } else { 0.0 })
                     + (if rebounded { 1.0 } else { 0.0 }));
    harness::measure(str(name, "settled, facing the way it came, thrown back within bounds"), if standing { 1.0 } else { 0.0 });
    harness::measure(str(name, "fastest back off the step, as a share of the speed it came at"), rebound / STEP_SPEED);
    harness::measure(str(name, "fastest over the ground in the last ", SETTLE_SECONDS, " s"), settle);
    harness::measure(str(name, "furthest rolled back from its furthest forward, m"), rolled_back);
    harness::measure(str(name, "the furthest a rebound may roll back, m"), rollback);
    harness::measure(str(name, "ground speed at the end"), motion::ground_speed(last));
    harness::measure(str(name, "tyres' furthest reach past the step's face"), reach_of(r, run.trace).tyre_max - WALL_AT);
    harness::measure(str(name, "front of the car past the step's face at the end"), front);
    harness::within(str(name, "lean of the chassis' up at the end, degrees"), motion::lean_degrees(last.at), 0.0, 30.0);
    if continuous {
        harness::within(str(name, "deepest a tyre sinks into the step"), inside, -100.0, 0.05);
    } else {
        // Finding: the design's 0.05 m is not met without continuous collision.
        harness::within(str(name, "finding, design's 0.05 m not met: deepest a tyre sinks into the step"), inside, -100.0, 0.12);
    }
}

// The fastest the car moves over the ground in the trace's last SETTLE_SECONDS.
fn settle_speed(trace: scenario::Sample[:]) -> f32 {
    let from = trace[trace.len - 1].time - SETTLE_SECONDS;
    var out: f32 = 0.0;
    for sample in trace {
        if sample.time >= from { out = max(out, motion::ground_speed(sample)); }
    }
    return out;
}

// The furthest the chassis goes back from the furthest forward it reached, where it met the step.
fn peak_rollback(trace: scenario::Sample[:]) -> f32 {
    var furthest: f32 = -100.0;
    var out:      f32 = 0.0;
    for sample in trace {
        furthest = max(furthest, sample.at.p.z);
        out = max(out, furthest - sample.at.p.z);
    }
    return out;
}

// How far a car thrown back at MAX_REBOUND of the step's approach coasts under its tyres' rolling drag
// before it stands: v^2 / 2a.
fn rollback_bound(r: rig::Rig, gravity: f32) -> f32 {
    let speed = MAX_REBOUND * STEP_SPEED;
    return speed * speed / (2.0 * theory::rolling_drag(r, gravity) / theory::effective_mass(r));
}
