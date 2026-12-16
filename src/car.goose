// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A car on four wheel joints: its chassis from a car spec (carspec.goose), a wheel at each corner
// (wheel.goose) sprung as the ride asks (suspension.goose), and the driver's controls turned into what
// each wheel is told. Everything a car does goes through the wheel seam, so a different kind of wheel
// changes `wheel` and nothing here.

namespace car;

import carspec;
import frame;
import math;
import physics;
import suspension;
import vec;
import wheel;

// The wheels' order, and how many there are.
let FRONT_LEFT = 0;
let FRONT_RIGHT = 1;
let REAR_LEFT = 2;
let REAR_RIGHT = 3;
let WHEELS = 4;

// What the driver asks, each from its rest: throttle from -1 (reverse) to 1, the pedal brake and the
// handbrake from 0 to 1, and steer from -1 (right lock) to 1 (left lock). A brake beats the throttle.
struct Controls { throttle: f32, brake: f32, handbrake: f32, steer: f32 }

let COASTING = Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0 };

// Where a car starts: the chassis's origin and rotation, and how far below the loaded rest the wheels
// hang (0 is the loaded rest; the spring-free hub is `rest_travel` below it; negative presses them in).
struct Spawn { position: float3, rotation: physics::Quat, hang: f32 }

struct Car {
    spec:    carspec::Spec,
    corners: suspension::Corners,
    chassis: physics::Body,
    wheels:  wheel::Wheel[4],
}

fn create(world: physics::World, spec: carspec::Spec, spawn: Spawn) -> Car {
    let c = spec.chassis;
    let chassis = physics::create_body(world, physics::BodyDef {
        body_type: physics::DYNAMIC,
        position:  spawn.position,
        rotation:  spawn.rotation,
        ..
    });
    add_shapes(chassis, spec);
    physics::set_mass_data(chassis, physics::MassData {
        mass:   c.mass,
        center: c.center,
        inertia: physics::Mat3 { cx: float3 { c.inertia.x, 0.0, 0.0 }, cy: float3 { 0.0, c.inertia.y, 0.0 },
                                 cz: float3 { 0.0, 0.0, c.inertia.z } },
    });
    let corners = suspension::derive(spec, length(physics::gravity(world)));
    let wheels = [
        wheel::build(world, chassis, wheel_def(spec, corners.front, spec.front, 1.0, true), spawn.hang),
        wheel::build(world, chassis, wheel_def(spec, corners.front, spec.front, -1.0, true), spawn.hang),
        wheel::build(world, chassis, wheel_def(spec, corners.rear, spec.rear, 1.0, false), spawn.hang),
        wheel::build(world, chassis, wheel_def(spec, corners.rear, spec.rear, -1.0, false), spawn.hang),
    ];
    return Car { spec: spec, corners: corners, chassis: chassis, wheels: wheels };
}

// The tub, and a probe above each wheel that a tyre reaches at full bump, so a wheel that collided with
// its chassis would show at once.
fn add_shapes(chassis: physics::Body, spec: carspec::Spec) {
    let c = spec.chassis;
    let def = physics::ShapeDef {
        material:         physics::SurfaceMaterial { friction: c.friction, .. },
        update_body_mass: false,
        ..
    };
    physics::create_box_shape(chassis, def, c.tub, at(c.tub_position));
    let sides: f32[2] = [1.0, -1.0];
    for z in [spec.front.z, spec.rear.z] {
        for side in sides {
            physics::create_box_shape(chassis, def, c.fender, at(float3 { side * c.fender_x, c.fender_height, z }));
        }
    }
}

fn at(p: float3) -> physics::Transform {
    return physics::Transform { p: p, q: physics::quat_identity };
}

// The wheel at one side of an axle; `side` is 1 on the left and -1 on the right.
fn wheel_def(spec: carspec::Spec, corner: suspension::Corner, axle: carspec::Axle, side: f32, steered: bool) -> wheel::Def {
    var spring = corner.spring;
    spring.anchor.x *= side;
    let s = spec.steering;
    return wheel::Def {
        tyre:     spec.tyre,
        spring:   spring,
        steered:  steered,
        steering: wheel::Steering { hertz: s.hertz, damping_ratio: s.damping_ratio, max_torque: s.max_torque, limit: s.limit },
        hold:     spec.hold,
    };
}

// The wheel base and the track, which the steering geometry follows.
fn wheelbase(spec: carspec::Spec) -> f32 {
    return spec.front.z - spec.rear.z;
}

// The angles of the left and right front wheels for a steer command: Ackermann, so that both wheels
// are tangent to circles about one point on the rear axle's line. A full command is `inner_lock` on the
// inside wheel; the command scales the equivalent bicycle's tangent, so half a command is about half
// the turn at any speed.
fn steering_angles(spec: carspec::Spec, steer: f32) -> f32, f32 {
    let l = wheelbase(spec);
    let half = spec.half_track;
    let lock_radius = l / tan(spec.steering.inner_lock) + half;
    let turn = abs(clamp(steer, -1.0, 1.0)) * (l / lock_radius);
    let inner = atan(l * turn / (l - half * turn));
    let outer = atan(l * turn / (l + half * turn));
    if steer >= 0.0 { return inner, outer; }
    return -outer, -inner;
}

// What a wheel of `axle` is told: a brake holds it at a stop with the brake's torque, else the throttle
// drives it towards a speed it cannot reach, with the throttle's share of the torque; with neither it
// turns free.
fn wheel_command(spec: carspec::Spec, axle: carspec::Axle, c: Controls, steer_angle: f32) -> wheel::Command {
    let braking = clamp(c.brake, 0.0, 1.0) * axle.pedal_brake_torque + clamp(c.handbrake, 0.0, 1.0) * axle.handbrake_torque;
    if braking > 0.0 {
        return wheel::Command { spin_speed: 0.0, spin_torque: braking, steer_angle: steer_angle };
    }
    let throttle = clamp(c.throttle, -1.0, 1.0);
    let target = spec.drive.target_speed / spec.tyre.radius;
    return wheel::Command {
        spin_speed:  if throttle < 0.0 { -target } else { target },
        spin_torque: abs(throttle) * spec.drive.torque_per_wheel,
        steer_angle: steer_angle,
    };
}

// Sets every wheel's command from the controls.
fn apply(car: Car&, c: Controls) {
    let left, right = steering_angles(car.spec, c.steer);
    wheel::apply(car.wheels[FRONT_LEFT], wheel_command(car.spec, car.spec.front, c, left));
    wheel::apply(car.wheels[FRONT_RIGHT], wheel_command(car.spec, car.spec.front, c, right));
    wheel::apply(car.wheels[REAR_LEFT], wheel_command(car.spec, car.spec.rear, c, 0.0));
    wheel::apply(car.wheels[REAR_RIGHT], wheel_command(car.spec, car.spec.rear, c, 0.0));
}

// Gives the whole car this velocity with every wheel rolling along with it.
fn set_velocity(car: Car, velocity: float3) {
    physics::set_linear_velocity(car.chassis, velocity);
    for w in car.wheels { wheel::roll_with(w, car.spec.tyre, velocity); }
}

fn read(car: Car, sub_step: f32) -> wheel::State[4] {
    return [
        wheel::read(car.wheels[FRONT_LEFT], sub_step),
        wheel::read(car.wheels[FRONT_RIGHT], sub_step),
        wheel::read(car.wheels[REAR_LEFT], sub_step),
        wheel::read(car.wheels[REAR_RIGHT], sub_step),
    ];
}
