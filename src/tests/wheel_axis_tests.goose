// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W0, the axes probe: which axes of a wheel joint's frames are the suspension, the spin and the steering.
// Goose's WheelJointDef comment and the Box3D solver disagree, and every later wheel test rests on which
// is right, so this runs first and on its own: one wheel on a static chassis, no gravity, no contacts.

namespace wheel_axis_tests;

import math;
import physics;
import tests.harness;

// Impulses are sized to a velocity, so the result does not depend on the probe wheel's mass.
let PUSH_SPEED: f32 = 4.0;
let SPIN_SPEED: f32 = 10.0;
let PROBE_STEPS = 30;
let PROBE_STEP: f32 = 1.0 / 60.0;
let PROBE_SUB_STEPS = 4;
let SUSPENSION_HERTZ: f32 = 2.0;
let STEER_TARGET:     f32 = 0.3;

// How far the wheel slid along each world axis at its farthest, and how much of an angular impulse it kept.
struct Reach { slide: float3, spin_kept: float3 }

// A static chassis and a wheel joined at the origin, both joint frames turned by `frame`.
struct Probe { world: physics::World, wheel: physics::Body, joint: physics::WheelJoint }

fn build(frame: physics::Quat, steering: bool) -> Probe {
    let world = physics::create_world(physics::WorldDef { gravity: float3 { 0.0, 0.0, 0.0 }, .. });
    let chassis = physics::create_body(world, physics::BodyDef { .. });
    let wheel = physics::create_body(world, physics::BodyDef { body_type: physics::DYNAMIC, .. });
    physics::create_sphere_shape(wheel, physics::ShapeDef { density: 500.0, .. },
                                 physics::Sphere { center: float3 { 0.0, 0.0, 0.0 }, radius: 0.3 });
    let at_origin = physics::Transform { p: float3 { 0.0, 0.0, 0.0 }, q: frame };
    let joint = physics::create_wheel_joint(world, physics::WheelJointDef {
        base:                   physics::JointDef { body_a: chassis, body_b: wheel, frame_a: at_origin, frame_b: at_origin, .. },
        suspension_hertz:       SUSPENSION_HERTZ,
        enable_steering:        steering,
        steering_hertz:         10.0,
        steering_damping_ratio: 1.0,
        max_steering_torque:    1000.0,
        target_steering_angle:  if steering { STEER_TARGET } else { 0.0 },
        ..
    });
    return Probe { world: world, wheel: wheel, joint: joint };
}

fn run_steps(p: Probe) {
    for _ in PROBE_STEPS { physics::step(p.world, PROBE_STEP, PROBE_SUB_STEPS); }
}

fn component(v: float3, axis: i64) -> f32 {
    return if axis == 0 { v.x } else if axis == 1 { v.y } else { v.z };
}

fn unit(axis: i64) -> float3 {
    return float3 { if axis == 0 { 1.0 } else { 0.0 }, if axis == 1 { 1.0 } else { 0.0 },
                    if axis == 2 { 1.0 } else { 0.0 } };
}

// The farthest the wheel gets along `axis` after a push along it, each push in a world of its own.
fn slide_along(frame: physics::Quat, axis: i64) -> f32 {
    let p = build(frame, false);
    defer physics::destroy(p.world);
    physics::apply_linear_impulse_to_center(p.wheel, unit(axis) * (PUSH_SPEED * physics::mass(p.wheel)), true);
    var reach: f32 = 0.0;
    for _ in PROBE_STEPS {
        physics::step(p.world, PROBE_STEP, PROBE_SUB_STEPS);
        reach = max(reach, abs(component(physics::position(p.wheel), axis)));
    }
    return reach;
}

// The share of a spin about `axis` that is left after the probe's steps.
fn spin_kept_about(frame: physics::Quat, axis: i64) -> f32 {
    let p = build(frame, false);
    defer physics::destroy(p.world);
    let inertia = component(physics::rotational_inertia(p.wheel).cx, 0);
    physics::apply_angular_impulse(p.wheel, unit(axis) * (SPIN_SPEED * inertia), true);
    run_steps(p);
    return component(physics::angular_velocity(p.wheel), axis) / SPIN_SPEED;
}

fn reach_of(frame: physics::Quat) -> Reach {
    return Reach {
        slide:     float3 { slide_along(frame, 0), slide_along(frame, 1), slide_along(frame, 2) },
        spin_kept: float3 { spin_kept_about(frame, 0), spin_kept_about(frame, 1), spin_kept_about(frame, 2) },
    };
}

fn report(name: const u8[:], r: Reach) {
    harness::measure(str(name, " slide x"), r.slide.x);
    harness::measure(str(name, " slide y"), r.slide.y);
    harness::measure(str(name, " slide z"), r.slide.z);
    harness::measure(str(name, " spin kept x"), r.spin_kept.x);
    harness::measure(str(name, " spin kept y"), r.spin_kept.y);
    harness::measure(str(name, " spin kept z"), r.spin_kept.z);
}

fn run() {
    // Identity frames: the solver's own axes, as Box3D's wheel joint code reads them.
    let plain = reach_of(physics::quat_identity);
    report("W0 identity frames", plain);
    harness::check("W0: the wheel slides along the frame's x, the suspension axis",
                   plain.slide.x > 0.05 && plain.slide.y < 0.001 && plain.slide.z < 0.001);
    harness::check("W0: the wheel keeps a spin about the frame's z, the spin axis",
                   plain.spin_kept.z > 0.95 && abs(plain.spin_kept.x) < 0.05 && abs(plain.spin_kept.y) < 0.05);

    // The box car's frames: both turned by the same 120 degrees about (1, 1, 1), which takes x to y, y to z
    // and z to x, so the suspension is world up, the spin axis is the world x and the steering is about up.
    let turned = physics::Quat { x: 0.5, y: 0.5, z: 0.5, w: 0.5 };
    let car = reach_of(turned);
    report("W0 car frames", car);
    harness::check("W0: in the car's frames the wheel slides along up (y)",
                   car.slide.y > 0.05 && car.slide.x < 0.001 && car.slide.z < 0.001);
    harness::check("W0: in the car's frames the wheel spins about x, the axle",
                   car.spin_kept.x > 0.95 && abs(car.spin_kept.y) < 0.05 && abs(car.spin_kept.z) < 0.05);
    steering_turns_left(turned);
}

// A positive steering target turns the wheel about up, so that where it rolls leans towards +x: a left turn.
fn steering_turns_left(frame: physics::Quat) {
    let p = build(frame, true);
    defer physics::destroy(p.world);
    run_steps(p);
    run_steps(p);
    let angle = physics::steering_angle(p.joint);
    let rolls_towards = physics::rotate(physics::rotation(p.wheel), float3 { 0.0, 0.0, 1.0 });
    harness::measure("W0 steering angle", angle);
    harness::measure("W0 rolling direction x", rolls_towards.x);
    harness::check("W0: a positive steering target reaches its angle", abs(angle - STEER_TARGET) < 0.02);
    harness::check("W0: a positive steering angle turns the wheel towards +x, a left turn",
                   rolls_towards.x > 0.25 && abs(rolls_towards.y) < 0.01);
}
