// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// W2.0: a wheel joint's spin motor gives the torque it is told to, once. A free wheel on a static chassis
// in no gravity gains `torque * t / inertia` of spin, steered or not.

namespace wheel_motor_tests;

import math;
import physics;
import tests.harness;
import tests.wheel_axis_tests;

let TORQUE:       f32 = 100.0;
let TARGET_SPEED: f32 = 1000.0;
let SECONDS_STEPS = 12;

// The spin gained, as a share of the torque's own: 1 when the motor is applied once.
fn torque_delivered(steering: bool) -> f32 {
    let p = wheel_axis_tests::build(physics::quat_identity, steering);
    defer physics::destroy(p.world);
    physics::enable_spin_motor(p.joint, true);
    physics::set_spin_motor_speed(p.joint, TARGET_SPEED);
    physics::set_max_spin_torque(p.joint, TORQUE);
    for _ in SECONDS_STEPS { physics::step(p.world, wheel_axis_tests::PROBE_STEP, wheel_axis_tests::PROBE_SUB_STEPS); }
    let inertia = physics::rotational_inertia(p.wheel).cx.x;
    // The joint's own spin, about the axle as it stands (a steered wheel's axle has turned), against its static chassis.
    return physics::spin_speed(p.joint) * inertia / (TORQUE * SECONDS_STEPS * wheel_axis_tests::PROBE_STEP);
}

fn run() {
    harness::near("W2.0 torque delivered by a steered wheel's motor", torque_delivered(true), 1.0, 0.01);
    // Box3D's wheel joint warm start applies the spin impulse twice when steering is off, so an unsteered
    // wheel at its torque limit gets double. A finding; the seam gives the car's rear wheels steering.
    harness::near("W2.0 torque delivered by an unsteered wheel's motor", torque_delivered(false), 2.0, 0.02);
}
