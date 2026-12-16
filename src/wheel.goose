// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The wheel seam (D-RVOUF5ERZNJVVNK6): one wheel on one Box3D wheel joint, behind three calls, so that a
// cast-based wheel replaces this module and nothing above it. `build` makes the body, shape and joint
// from a definition, `apply` sets the motor and the steering target, and `read` says what the wheel is
// doing. The vehicle layer above (car.goose) speaks in these terms alone.

namespace wheel;

import frame;
import math;
import physics;
import vec;

// Both joint frames carry this rotation, a third of a turn about (1, 1, 1), which takes a frame's x to
// the chassis's up, its y to forward and its z to the axle. Box3D's solver slides a wheel joint along
// frame a's x, spins it about frame b's z and steers it about frame a's x (Goose's own comment says
// otherwise; W0, src/tests/wheel_axis_tests.goose, shows which is right).
let FRAME = physics::Quat { x: 0.5, y: 0.5, z: 0.5, w: 0.5 };

// The tyre: a cylinder hull of `sides` sides, or a sphere when `sides` is 0. Its mass data is given
// outright, so the solver sees exactly these numbers and not what a shape's density would sum to.
struct Tyre {
    mass:               f32,
    inertia:            float3, // about the wheel's own axes, the axle being x
    radius:             f32,
    width:              f32,
    friction:           f32,
    rolling_resistance: f32,
    sides:              i64,
}

// The Box3D hull limit on a cylinder's sides.
let MAX_SIDES = 32;

// The suspension, as the joint wants it: a spring on the joint's reduced mass (suspension.goose derives it
// from the frequency a driver feels). `anchor` is the spring-free hub in the chassis frame, `rest_travel`
// how far the loaded car presses the wheel above it, and `lower` and `upper` the joint's travel limits.
struct Spring {
    anchor:        float3,
    rest_travel:   f32,
    hertz:         f32,
    damping_ratio: f32,
    lower:         f32,
    upper:         f32,
}

struct Steering { hertz: f32, damping_ratio: f32, max_torque: f32, limit: f32 }

// How rigidly the joint holds what it holds: its lateral hold, its stops.
struct Hold { hertz: f32, damping_ratio: f32 }

struct Def { tyre: Tyre, spring: Spring, steered: bool, steering: Steering, hold: Hold }

// What the vehicle asks of a wheel: the driveline's torque about its spin axis, signed and positive forward,
// the torque of its brake, which holds the wheel from turning at either sign, and the angle to steer to. A
// wheel with neither torque turns free.
struct Command { drive_torque: f32, brake_torque: f32, steer_angle: f32 }

let FREE = Command { drive_torque: 0.0, brake_torque: 0.0, steer_angle: 0.0 };

struct Wheel {
    body:    physics::Body,
    joint:   physics::WheelJoint,
    chassis: physics::Body,
    steered: bool,
    applied: Command,
}

// What a wheel is doing, in the world frame unless said. Forces are per second, from the contact
// impulses of the last sub-step.
struct State {
    hub:                float3, // the wheel's centre in the world
    travel:             f32,    // along the suspension, up positive, from the spring-free hub
    spin_speed:         f32,    // about the axle, against the chassis
    steering_angle:     f32,
    normal_force:       f32,
    friction_force:     float3, // on the wheel
    linear_separation:  f32,    // how far the hub is off the suspension's line
    angular_separation: f32,    // how far the axle is off square to the suspension
    grounded:           bool,   // touching anything but its chassis
    touches_chassis:    bool,
}

// Makes the wheel hanging `hang` below where the loaded chassis presses it, on `chassis` where it is now.
fn build(world: physics::World, chassis: physics::Body, def: Def, hang: f32) -> Wheel {
    let at = physics::transform(chassis);
    let hub = def.spring.anchor + frame::UP * (def.spring.rest_travel - hang);
    let body = physics::create_body(world, physics::BodyDef {
        body_type:           physics::DYNAMIC,
        position:            physics::transform_point(at, hub),
        rotation:            at.q,
        allow_fast_rotation: true, // a wheel spins past 0.25 pi per step, where Box3D clamps it otherwise
        ..
    });
    add_tyre(body, def.tyre);
    let joint = physics::create_wheel_joint(world, joint_def(chassis, body, def));
    return Wheel { body: body, joint: joint, chassis: chassis, steered: def.steered, applied: FREE };
}

fn add_tyre(body: physics::Body, tyre: Tyre) {
    let shape_def = physics::ShapeDef {
        material:         physics::SurfaceMaterial { friction: tyre.friction, rolling_resistance: tyre.rolling_resistance, .. },
        update_body_mass: false,
        ..
    };
    if tyre.sides == 0 {
        physics::create_sphere_shape(body, shape_def, physics::Sphere { center: float3_0, radius: tyre.radius });
    } else {
        // The cylinder hull stands along y; a quarter turn about z lays it along the axle.
        let hull = physics::create_cylinder_hull(tyre.width, tyre.radius, -0.5 * tyre.width, tyre.sides);
        defer physics::destroy(hull);
        let to_axle = physics::Transform { p: float3_0, q: physics::quat_axis_angle(frame::FORWARD, 0.5 * PI as f32) };
        physics::create_transformed_hull_shape(body, shape_def, hull, to_axle, float3_1);
    }
    let i = tyre.inertia;
    physics::set_mass_data(body, physics::MassData {
        mass:    tyre.mass,
        center:  float3_0,
        inertia: physics::Mat3 { cx: float3 { i.x, 0.0, 0.0 }, cy: float3 { 0.0, i.y, 0.0 }, cz: float3 { 0.0, 0.0, i.z } },
    });
}

fn joint_def(chassis: physics::Body, wheel: physics::Body, def: Def) -> physics::WheelJointDef {
    let s = def.spring;
    let st = def.steering;
    let reach = if def.steered { st.limit } else { 0.0 };
    return physics::WheelJointDef {
        base: physics::JointDef {
            body_a:                   chassis,
            body_b:                   wheel,
            frame_a:                  physics::Transform { p: s.anchor, q: FRAME },
            frame_b:                  physics::Transform { p: float3_0, q: FRAME },
            constraint_hertz:         def.hold.hertz,
            constraint_damping_ratio: def.hold.damping_ratio,
            ..
        },
        suspension_hertz:         s.hertz,
        suspension_damping_ratio: s.damping_ratio,
        enable_suspension_limit:  true,
        lower_suspension_limit:   s.lower,
        upper_suspension_limit:   s.upper,
        enable_spin_motor:        true,
        // Every wheel is a steering one: an unsteered wheel is held straight by a zero limit, because the
        // joint warm-starts the spin impulse twice without steering (W2.0).
        enable_steering:        true,
        steering_hertz:         st.hertz,
        steering_damping_ratio: st.damping_ratio,
        max_steering_torque:    st.max_torque,
        enable_steering_limit:  true,
        lower_steering_limit:   -reach,
        upper_steering_limit:   reach,
        ..
    };
}

fn same(a: Command, b: Command) -> bool {
    return a.drive_torque == b.drive_torque && a.brake_torque == b.brake_torque && a.steer_angle == b.steer_angle;
}

// The wheel's spin axis in the world: the z of the joint's frame on the wheel, along which a positive spin
// rolls the wheel forward.
fn spin_axis(w: Wheel) -> float3 {
    let at = physics::transform(w.body);
    let frame_b = physics::local_frame_b(w.joint.joint);
    return physics::rotate(physics::mul(at.q, frame_b.q), float3 { 0.0, 0.0, 1.0 });
}

// Sets the wheel's brake and steering target and puts the drive torque on it. The brake is the joint's spin
// motor held at a speed of 0 with the brake's torque as its limit. The drive torque is an equal and opposite
// pair on the wheel and the chassis it turns against, a continuous torque, which Box3D integrates across
// every sub-step of the step (the joint's own readout holds the last sub-step's alone), so the angular
// impulse the driveline delivers over a step is its torque times the step. A changed command wakes the
// wheel's island: a sleeping car must answer the throttle, and Box3D's joint setters do not wake it (W1).
fn apply(w: Wheel&, cmd: Command) {
    physics::set_spin_motor_speed(w.joint, 0.0);
    physics::set_max_spin_torque(w.joint, max(cmd.brake_torque, 0.0));
    if w.steered { physics::set_target_steering_angle(w.joint, cmd.steer_angle); }
    if !same(w.applied, cmd) { physics::wake_bodies(w.joint.joint); }
    if cmd.drive_torque != 0.0 {
        let torque = spin_axis(w) * cmd.drive_torque;
        physics::apply_torque(w.body, torque, true);
        physics::apply_torque(w.chassis, -torque, true);
    }
    w.applied = cmd;
}

// Gives the wheel the chassis's velocity and the spin that rolls it along, so a scenario starts with
// the car moving and no slip to settle.
fn roll_with(w: Wheel, tyre: Tyre, velocity: float3) {
    let at = physics::transform(w.chassis);
    let axle = physics::rotate(at.q, frame::LEFT);
    let ahead = physics::rotate(at.q, frame::FORWARD);
    physics::set_linear_velocity(w.body, velocity);
    physics::set_angular_velocity(w.body, physics::angular_velocity(w.chassis) + axle * (dot(velocity, ahead) / tyre.radius));
}

// What the wheel is doing now. `sub_step` is the length of the solver's sub-step, which the contact
// impulses are per.
fn read(w: Wheel, sub_step: f32) -> State {
    let chassis_at = physics::transform(w.chassis);
    let wheel_at = physics::transform(w.body);
    let frame_a = physics::local_frame_a(w.joint.joint);
    let frame_b = physics::local_frame_b(w.joint.joint);
    let suspension = physics::rotate(physics::mul(chassis_at.q, frame_a.q), float3 { 1.0, 0.0, 0.0 });
    let hub = physics::transform_point(wheel_at, frame_b.p);
    let anchor = physics::transform_point(chassis_at, frame_a.p);
    var state = State {
        hub:            physics::position(w.body),
        travel:         dot(hub - anchor, suspension),
        spin_speed:     physics::spin_speed(w.joint),
        steering_angle: physics::steering_angle(w.joint),
        ..
    };
    // The joint's own separations are not used: for a wheel joint its linear one counts the travel along
    // the suspension, which is no error (W1). What the joint holds is the hub on the suspension's line and
    // the axle square to it.
    let off_line = hub - anchor - suspension * state.travel;
    let axle = physics::rotate(physics::mul(wheel_at.q, frame_b.q), float3 { 0.0, 0.0, 1.0 });
    state.linear_separation = length(off_line);
    state.angular_separation = abs(asin(clamp(dot(axle, suspension), -1.0, 1.0)));
    let contacts = physics::contacts(w.body);
    for m in contacts {
        let wheel_is_a = physics::body(m.shape_a).id == w.body.id;
        let other = physics::body(if wheel_is_a { m.shape_b } else { m.shape_a });
        var pressed = false;
        for i in m.point_count {
            let point = m.points[i];
            if point.separation < 0.0 || point.normal_impulse > 0.0 {
                pressed = true;
                state.normal_force += point.normal_impulse / sub_step;
            }
        }
        guard pressed else { continue; }
        if other.id == w.chassis.id { state.touches_chassis = true; } else { state.grounded = true; }
        // The friction impulse is on shape b; the wheel's share is its sign.
        state.friction_force += m.friction_impulse * ((if wheel_is_a { -1.0 } else { 1.0 }) / sub_step);
    }
    return state;
}
