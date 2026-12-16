// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// From the ride a driver feels (a body frequency and damping ratio) to what a Box3D wheel joint takes.
// The joint's spring is a soft constraint on the joint's reduced mass, which is about the wheel's own
// mass and not the car's, so its hertz is not the body's: a spring of body frequency f on a corner
// carrying `m_s` has stiffness k = m_s (2 pi f)^2, and the joint reaches that stiffness at
// sqrt(k / m_eff) / 2 pi hertz. Its damping ratio scales as the square root of the same ratio of masses.
// W1's ring-down measures whether this holds (src/tests/rest_tests.goose).

namespace suspension;

import carspec;
import math;
import vec;
import wheel;

// What a wheel joint needs at one corner, and the figures it follows from.
struct Corner {
    spring:       wheel::Spring,
    sprung_mass:  f32, // the chassis mass the corner carries
    reduced_mass: f32, // of the joint along its axis, at the rest pose
}

struct Corners { front: Corner, rear: Corner }

// The reduced mass of a wheel joint along up, between a chassis and a wheel: `1 / (invMassA + invMassB +
// (rA x n) . invIA (rA x n) + (rB x n) . invIB (rB x n))`, as the solver's `b3PrepareWheelJoint` forms it,
// with the joint frame on the wheel's centre (rB is zero) and the chassis's inertia on its own axes.
// `anchor` is the joint frame's position from the chassis's centre of mass.
fn reduced_mass(chassis_mass: f32, inertia: float3, wheel_mass: f32, anchor: float3) -> f32 {
    let inverse = 1.0 / chassis_mass + 1.0 / wheel_mass + anchor.z * anchor.z / inertia.x + anchor.x * anchor.x / inertia.z;
    return 1.0 / inverse;
}

fn corner(spec: carspec::Spec, axle: carspec::Axle, share: f32, gravity: f32) -> Corner {
    let c = spec.chassis;
    let omega = 2.0 * (PI as f32) * spec.ride.body_hertz;
    let sprung = c.mass * share / 2.0;
    let stiffness = sprung * omega * omega;
    // Under its share of the chassis, the spring is pressed by `rest`; the hub sits where the wheel
    // touches the ground, so the spring-free hub is that far below.
    let rest = gravity / (omega * omega);
    let anchor = float3 { spec.half_track, spec.tyre.radius - rest, axle.z };
    let reduced = reduced_mass(c.mass, c.inertia, spec.tyre.mass, anchor - c.center);
    return Corner {
        spring: wheel::Spring {
            anchor:        anchor,
            rest_travel:   rest,
            hertz:         sqrt(stiffness / reduced) / (2.0 * (PI as f32)),
            damping_ratio: spec.ride.damping_ratio * sqrt(sprung / reduced),
            lower:         rest - spec.ride.droop,
            upper:         rest + spec.ride.bump,
        },
        sprung_mass:  sprung,
        reduced_mass: reduced,
    };
}

// The corners of the left side; the right side is its mirror in x.
fn derive(spec: carspec::Spec, gravity: f32) -> Corners {
    let wheelbase = spec.front.z - spec.rear.z;
    let front_share = (spec.chassis.center.z - spec.rear.z) / wheelbase;
    return Corners {
        front: corner(spec, spec.front, front_share, gravity),
        rear:  corner(spec, spec.rear, 1.0 - front_share, gravity),
    };
}
