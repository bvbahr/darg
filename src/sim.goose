// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation: a Box3D world stepped at a fixed rate by commands alone. It never reads a device,
// a window or the frame clock; time here is a count of steps, so the same commands always produce the
// same world, on a screen or in a test.

namespace sim;

import command;
import frame;
import math;
import physics;
import tuning;

// Box3D's recommended solver sub-steps per step.
let SUB_STEPS = 4;

// A body's pose before and after the latest step: what a renderer interpolates between.
struct Pose { previous: physics::Transform, current: physics::Transform }

struct Sim {
    tuning:   tuning::Tuning,
    world:    physics::World,
    box:      physics::Body,
    box_pose: Pose,
    tick:     i64,
}

fn create(t: tuning::Tuning) -> Sim {
    let world = physics::create_world(physics::WorldDef { gravity: t.gravity, .. });

    // The ground's top face is the plane y = 0.
    let ground = physics::create_body(world, physics::BodyDef {
        position: float3 { 0.0, -t.ground.half_extents.y, 0.0 },
        ..
    });
    physics::create_box_shape(ground, physics::ShapeDef {
        material: physics::SurfaceMaterial { friction: t.ground.friction, .. },
        ..
    }, t.ground.half_extents);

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

    let start = physics::transform(box);
    return Sim { tuning: t, world: world, box: box,
                 box_pose: Pose { previous: start, current: start }, tick: 0 };
}

fn destroy(s: Sim&) {
    physics::destroy(s.world);
}

// Advances the world by one fixed step under `cmd`.
fn step(s: Sim&, cmd: command::Command) {
    let throttle = clamp(cmd.throttle, -1.0, 1.0);
    let steer = clamp(cmd.steer, -1.0, 1.0);
    let force = (frame::FORWARD * throttle + frame::RIGHT * steer) * s.tuning.box.push_force;
    physics::apply_force_to_center(s.box, force, true);
    physics::step(s.world, 1.0 / s.tuning.step_hz, SUB_STEPS);
    s.box_pose.previous = s.box_pose.current;
    s.box_pose.current = physics::transform(s.box);
    s.tick++;
}

// Simulated seconds so far: whole steps over the rate, so it never drifts.
fn elapsed(s: Sim&) -> f64 {
    return s.tick as f64 / s.tuning.step_hz;
}
