// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: a Box3D world stepped at a fixed rate by commands alone. It never reads a device,
// a window or the frame clock; time here is a count of steps, so the same commands always produce the
// same world, on a screen or in a test. The course's scripted targets are part of it: each is moved
// to its path's pose for the step count (target.goose), so they need no command at all.

namespace sim;

import command;
import course;
import course_world;
import frame;
import math;
import physics;
import pose;
import target;
import tuning;

// Box3D's recommended solver sub-steps per step.
let SUB_STEPS = 4;

struct Sim {
    tuning:   tuning::Tuning,
    course:   const course::Course&,
    world:    physics::World,
    box:      physics::Body,
    box_pose: pose::Pose,
    tick:     i64,
    // Each prop's pose across the latest step, for drawing.
    prop_poses: pose::Pose[..course::MAX_PROPS],
    // The course's bodies: each element's, then one per target, then one per prop, in the course's
    // order. The elements of a paved region share its body (course_world::build).
    bodies: physics::Body[>..],
}

// A world holding the course `c`, which must outlive it, and the stand-in box.
fn create(t: tuning::Tuning, c: const course::Course&) -> Sim {
    let world = physics::create_world(world_def(t));
    var bodies: physics::Body[>..] = [];
    let err = course_world::build(world, c, bodies);
    // course_load builds the same course into a world of its own before it hands it over.
    guard err.len == 0 else { abort(str("a checked course failed to build: ", err)); }

    let box = physics::create_body(world, physics::BodyDef {
        body_type: physics::DYNAMIC,
        position:  t.box.spawn,
        ..
    });
    physics::create_box_shape(box, physics::ShapeDef {
        density:  t.box.density,
        material: physics::SurfaceMaterial { friction: t.box.friction, .. },
        ..
    }, t.box.half_extents);

    var prop_poses: pose::Pose[..course::MAX_PROPS] = [];
    for p in c.props { prop_poses.push(pose::at_rest(p.transform)); }

    return Sim { tuning: t, course: c, world: world, box: box, box_pose: pose::at_rest(physics::transform(box)),
                 tick: 0, bodies: bodies, prop_poses: prop_poses };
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

// Advances the world by one fixed step under `cmd`.
fn step(s: Sim&, cmd: command::Command) {
    let seconds = 1.0 / s.tuning.step_hz;
    for i in s.course.targets.len {
        let pose = target::pose_at(s.course.targets[i].path, s.tick + 1, s.tuning.step_hz);
        physics::set_target_transform(target_body(s, i), pose, seconds, true);
    }
    let throttle = clamp(cmd.throttle, -1.0, 1.0);
    let steer = clamp(cmd.steer, -1.0, 1.0);
    let force = (frame::FORWARD * throttle + frame::RIGHT * steer) * s.tuning.box.push_force;
    physics::apply_force_to_center(s.box, force, true);
    physics::step(s.world, seconds, SUB_STEPS);
    pose::advance(s.box_pose, physics::transform(s.box));
    for i in s.prop_poses.len { pose::advance(s.prop_poses[i], physics::transform(prop_body(s, i))); }
    s.tick++;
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
