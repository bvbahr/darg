// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the scenarios predict, worked from a car's spec and the world's gravity, so that a prediction
// moves with the content and is never a number typed into a test.

namespace theory;

import carspec;
import math;
import suspension;

fn total_mass(spec: carspec::Spec) -> f32 {
    return spec.chassis.mass + 4.0 * spec.tyre.mass;
}

// The mass a push along the road feels: the car's, and the four wheels' spin as inertia.
fn effective_mass(spec: carspec::Spec) -> f32 {
    return total_mass(spec) + 4.0 * spec.tyre.inertia.x / (spec.tyre.radius * spec.tyre.radius);
}

// The acceleration a torque of `torque` at each of the four wheels gives, grip permitting.
fn drive_acceleration(spec: carspec::Spec, torque: f32) -> f32 {
    return 4.0 * torque / (spec.tyre.radius * effective_mass(spec));
}

// The most a tyre can push the car along: the whole car's weight at the tyre's friction.
fn grip_acceleration(spec: carspec::Spec, gravity: f32) -> f32 {
    return spec.tyre.friction * gravity;
}

// The steady pitch, nose up in radians, of a car accelerating at `accel`: the drive's reaction moves load
// `m a h / L` from the front axle to the rear, and each axle's springs give by their share.
fn squat(spec: carspec::Spec, accel: f32, gravity: f32) -> f32 {
    let wheelbase = spec.front.z - spec.rear.z;
    let transfer = spec.chassis.mass * accel * spec.chassis.center.y / wheelbase;
    let corners = suspension::derive(spec, gravity);
    let omega = 2.0 * PI * spec.ride.body_hertz;
    let front_stiffness = 2.0 * corners.front.sprung_mass * omega * omega;
    let rear_stiffness = 2.0 * corners.rear.sprung_mass * omega * omega;
    return (transfer / front_stiffness + transfer / rear_stiffness) / wheelbase;
}

// The deceleration `total` of brake torque, over all four wheels, gives a rolling car, grip permitting.
fn brake_deceleration(spec: carspec::Spec, total: f32) -> f32 {
    return total / (spec.tyre.radius * effective_mass(spec));
}

// The deceleration of a car whose rear wheels alone slide, with load moving off them as it slows: the
// rear axle's static load, less `m a h / L`, at the tyre's friction, over the car's mass.
fn rear_lock_deceleration(spec: carspec::Spec, gravity: f32) -> f32 {
    let wheelbase = spec.front.z - spec.rear.z;
    let mass = total_mass(spec);
    let rear_share = 1.0 - (spec.chassis.center.z - spec.rear.z) / wheelbase;
    let h = spec.chassis.center.y;
    return spec.tyre.friction * rear_share * gravity / (1.0 + spec.tyre.friction * h / wheelbase);
}
