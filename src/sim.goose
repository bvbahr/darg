// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: a Box3D world stepped at a fixed rate by commands alone. It never reads a device,
// a window or the frame clock; time here is a count of steps, so the same commands always produce the
// same world, on a screen or in a test. It holds the course and the 4x4 driven on it. The course's
// scripted targets are part of it: each is moved to its path's pose for the step count (target.goose),
// so they need no command at all.

namespace sim;

import car;
import command;
import course;
import course_world;
import frame;
import mass;
import math;
import physics;
import pose;
import rig;
import target;
import tuning;
import vec;

// Solver sub-steps per step, twice Box3D's recommended 4: the solver's friction lets the 4x4, its centre of
// mass off the midline, turn a little in every sub-step under the throttle, so that at 4 it veers a degree
// in 9 s of full throttle, against a fifth of one at 8 (W2.1). The chassis's 742 boxes' collision, not the
// solver, costs most of a step, so the 8 cost next to nothing more.
let SUB_STEPS = 8;

// The span the displayed acceleration is the mean over: short enough to follow the car, long enough that a
// wheel's contact jitter does not flicker the readout.
let ACCELERATION_SECONDS: f32 = 0.1;

// Room for that span at the fastest step the tuning accepts (tuning::MAX_STEP_HZ, 1000 Hz, is 100 steps).
let MAX_ACCELERATIONS = 128;

struct Sim {
    tuning: tuning::Tuning,
    course: const course::Course&,
    world:  physics::World,
    car:    car::Car,
    start:  course::Start,
    // The chassis's, each wheel's and each prop's pose across the latest step, for drawing between steps.
    chassis_pose: pose::Pose,
    wheel_poses:  pose::Pose[rig::CORNERS],
    prop_poses:   pose::Pose[..course::MAX_PROPS],
    tick:         i64,
    // Whether the brake pedal is driving the car backwards: the latch `controls` takes and gives back.
    reversing: bool,
    // The forward speed the last step ended at and the steps' accelerations over the latest ACCELERATION_SECONDS,
    // a ring written at `accelerated`, which a reset empties.
    last_speed:    f32,
    accelerations: f32[..MAX_ACCELERATIONS],
    accelerated:   i64,
    // The course's bodies: each element's, then one per target, then one per prop, in the course's
    // order. The elements of a paved region share its body (course_world::build).
    bodies: physics::Body[>..],
}

// A world holding the course `c`, which must outlive it, and a car of rig `r` with the chassis's boxes
// `boxes`, at rest at the course's start `start`.
fn create(t: tuning::Tuning, c: const course::Course&, r: rig::Rig, boxes: const mass::Box[:], start: i64) -> Sim {
    let world = physics::create_world(world_def(t));
    let at = c.starts[start];
    let spawn = car::Spawn { position: spawn_position(at, r), rotation: course::rotation(at), hang: 0.0 };
    var s = Sim {
        tuning:        t,
        course:        c,
        world:         world,
        car:           car::create(world, r, boxes, spawn),
        start:         at,
        chassis_pose:  default<pose::Pose>(),
        wheel_poses:   [default<pose::Pose>(); rig::CORNERS],
        prop_poses:    [],
        tick:          0,
        reversing:     false,
        last_speed:    0.0,
        accelerations: [],
        accelerated:   0,
        bodies:        [],
    };
    let err = course_world::build(world, c, s.bodies);
    // course_load builds the same course into a world of its own before it hands it over.
    guard err.len == 0 else { abort(str("a checked course failed to build: ", err)); }
    for p in c.props { s.prop_poses.push(pose::at_rest(p.transform)); }
    settle_poses(s);
    return s;
}

// Where the vehicle frame's origin stands at rest at `start`, whose position is on the ground.
fn spawn_position(start: course::Start, r: rig::Rig) -> float3 {
    return start.position + frame::UP * r.standing_height;
}

// A surface's friction scales a tyre's only if the two are multiplied; Box3D's default, their
// geometric mean, takes the square root of their product and so of every contrast in the course. Shared with the wheel scenarios' worlds.
let FRICTION_MIXING = physics::MIX_MULTIPLY;

// The world's rules, for a test that builds a course alone to put its own bodies on it.
fn world_def(t: tuning::Tuning) -> physics::WorldDef {
    return physics::WorldDef { gravity: t.gravity, friction_mixing: FRICTION_MIXING, .. };
}

fn destroy(s: Sim&) {
    physics::destroy(s.world);
}

// The car's controls for a step and the reverse latch it leaves.
struct Driven {
    controls:  car::Controls,
    reversing: bool,
}

// Advances the world by one fixed step under `cmd`. A reset puts the car back at its start and every
// prop at its authored pose before the step, still and with no motion to draw from their old places.
fn step(s: Sim&, cmd: command::Command) {
    let seconds = 1.0 / s.tuning.step_hz;
    for i in s.course.targets.len {
        let pose = target::pose_at(s.course.targets[i].path, s.tick + 1, s.tuning.step_hz);
        physics::set_target_transform(target_body(s, i), pose, seconds, true);
    }
    if cmd.reset {
        car::place(s.car, spawn_position(s.start, s.car.rig), course::rotation(s.start));
        reset_props(s);
        settle_poses(s);
        s.last_speed = car::speed(s.car);
        s.accelerations.clear();
        s.accelerated = 0;
        s.reversing = false;
    }
    let driven = controls(cmd, car::planar_speed(s.car), s.reversing, s.tuning.vehicle.reverse_below);
    s.reversing = driven.reversing;
    car::apply(s.car, driven.controls, seconds);
    physics::step(s.world, seconds, SUB_STEPS);
    car::finish(s.car, seconds);
    car::land(s.car, seconds / SUB_STEPS);
    record_acceleration(s, seconds);
    pose::advance(s.chassis_pose, physics::transform(s.car.chassis));
    for w, i in s.car.wheels { pose::advance(s.wheel_poses[i], physics::transform(w.body)); }
    for i in s.prop_poses.len { pose::advance(s.prop_poses[i], physics::transform(prop_body(s, i))); }
    s.tick++;
}

// What the car tells the input side as the last step left it (car::feedback).
fn feedback(s: Sim&) -> command::Feedback {
    return car::feedback(s.car);
}

// Notes the forward acceleration the step just taken came to, from the forward speed it began at to the one it
// ended at over `seconds`, in the ring of the latest ACCELERATION_SECONDS of them.
fn record_acceleration(s: Sim&, seconds: f32) {
    let speed = car::speed(s.car);
    let a = (speed - s.last_speed) / seconds;
    s.last_speed = speed;
    let kept = clamp(floor(ACCELERATION_SECONDS / seconds + 0.5) as i64, 1, MAX_ACCELERATIONS);
    if s.accelerations.len < kept {
        s.accelerations.push(a);
    } else {
        s.accelerations[s.accelerated % kept] = a;
    }
    s.accelerated++;
}

// The car's forward acceleration, m/s², the mean of its steps' over the latest ACCELERATION_SECONDS; 0 before
// the first step. The steps' own are as jumpy as the contacts, which the mean smooths for the readout. Fixed steps
// make it, never the frame clock.
fn acceleration(s: Sim&) -> f32 {
    guard s.accelerations.len > 0 else { return 0.0; }
    var sum: f32 = 0.0;
    for a in s.accelerations { sum += a; }
    return sum / s.accelerations.len;
}

// What the car's driver does for `cmd` at planar speed `speed` with the reverse latch `reversing`: the commands,
// each held to its range, and the latch they leave. The brake pedal drives backwards, as a game's single brake
// pedal does, from the step the throttle is off and the car is slower over the ground than `reverse_below`, and
// keeps doing so at any speed while the brake stays held and the throttle off. Planar speed enters it, and
// the latch holds it, because forward speed alone passes through zero for a car spinning at road speed, and a
// threshold alone would brake a car that has just begun to reverse back to a hover at it.
fn controls(cmd: command::Command, speed: f32, reversing: bool, reverse_below: f32) -> Driven {
    let throttle = clamp(cmd.throttle, 0.0, 1.0);
    let brake = clamp(cmd.brake, 0.0, 1.0);
    let pedal = brake > 0.0 && throttle == 0.0;
    let backwards = pedal && (reversing || speed < reverse_below);
    return Driven {
        controls: car::Controls {
            throttle:  if backwards { -brake } else { throttle },
            brake:     if backwards { 0.0 } else { brake },
            handbrake: clamp(cmd.handbrake, 0.0, 1.0),
            steer:     -clamp(cmd.steer, -1.0, 1.0), // the car's steer is towards its left
        },
        reversing: backwards,
    };
}

// Forgets the motion between steps: the chassis and the wheels are drawn where they are now.
fn settle_poses(s: Sim&) {
    s.chassis_pose = pose::at_rest(physics::transform(s.car.chassis));
    for w, i in s.car.wheels { s.wheel_poses[i] = pose::at_rest(physics::transform(w.body)); }
}

// Puts every prop back at its authored pose, at rest. The rest of the world carries on from where it is.
fn reset_props(s: Sim&) {
    for i in s.prop_poses.len {
        let body = prop_body(s, i);
        let authored = s.course.props[i].transform;
        physics::set_transform(body, authored.p, authored.q);
        physics::set_linear_velocity(body, float3_0);
        physics::set_angular_velocity(body, float3_0);
        physics::set_awake(body, true);
        s.prop_poses[i] = pose::at_rest(authored);
    }
}

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn elapsed(s: Sim&) -> f64 {
    return s.tick as f64 / s.tuning.step_hz;
}

fn element_body(s: Sim&, i: i64) -> physics::Body {
    return s.bodies[i];
}

fn target_body(s: Sim&, i: i64) -> physics::Body {
    return s.bodies[s.course.elements.len + i];
}

fn prop_body(s: Sim&, i: i64) -> physics::Body {
    return s.bodies[s.course.elements.len + s.course.targets.len + i];
}

// Prop `i`'s pose `alpha` of the way from the last step to the current one, for drawing.
fn prop_pose(s: Sim&, i: i64, alpha: f32) -> physics::Transform {
    return pose::between(s.prop_poses[i], alpha);
}

// Target `i`'s pose `alpha` of the way from the last step to the current one, for drawing.
fn target_pose(s: Sim&, i: i64, alpha: f32) -> physics::Transform {
    let path = s.course.targets[i].path;
    let poses = pose::Pose { previous: target::pose_at(path, max(s.tick - 1, 0), s.tuning.step_hz),
                             current: target::pose_at(path, s.tick, s.tuning.step_hz) };
    return pose::between(poses, alpha);
}
