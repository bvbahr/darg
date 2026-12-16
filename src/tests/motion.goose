// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a chassis transform and velocity say about how the car moves, in the car's own terms. Angles are
// radians; a left turn is positive yaw, nose up is positive pitch, and a left side raised is positive roll.

namespace motion;

import frame;
import math;
import physics;
import tests.scenario;
import vec;

fn forward(at: physics::Transform) -> float3 {
    return physics::rotate(at.q, frame::FORWARD);
}

fn heading(at: physics::Transform) -> f32 {
    let f = forward(at);
    return atan2(f.x, f.z);
}

fn pitch(at: physics::Transform) -> f32 {
    return asin(forward(at).y);
}

fn roll(at: physics::Transform) -> f32 {
    return asin(physics::rotate(at.q, frame::LEFT).y);
}

// A sample's pitch, for `mean`.
fn pitch_of(s: scenario::Sample) -> f32 {
    return pitch(s.at);
}

// A sample's roll, for `mean`.
fn roll_of(s: scenario::Sample) -> f32 {
    return roll(s.at);
}

// The turn's curvature, yaw rate over speed, for `mean`.
fn curvature_of(s: scenario::Sample) -> f32 {
    return yaw_rate(s) / speed(s);
}

// How fast the chassis moves over the ground, whichever way it points.
fn ground_speed(s: scenario::Sample) -> f32 {
    return length(float3 { s.velocity.x, 0.0, s.velocity.z });
}

// The centripetal acceleration of a steady turn, yaw rate times the speed over the ground (a sliding car
// does not move the way it points), for `mean`.
fn lateral_acceleration_of(s: scenario::Sample) -> f32 {
    return yaw_rate(s) * ground_speed(s);
}

// The angle between where the chassis points and where it moves, to its left positive, for `mean`.
fn sideslip_of(s: scenario::Sample) -> f32 {
    return atan2(sideways(s), speed(s));
}

// Speed along the car's own forward.
fn speed(s: scenario::Sample) -> f32 {
    return dot(s.velocity, forward(s.at));
}

// Speed across the car, to its left.
fn sideways(s: scenario::Sample) -> f32 {
    return dot(s.velocity, physics::rotate(s.at.q, frame::LEFT));
}

// Yaw rate, a left turn positive.
fn yaw_rate(s: scenario::Sample) -> f32 {
    return s.spin.y;
}

// The first sample at or after `seconds`.
fn at_time(trace: scenario::Sample[:], seconds: f32) -> scenario::Sample {
    for s in trace {
        if s.time >= seconds - 1.0e-4 { return s; }
    }
    return trace[trace.len - 1];
}

// The mean of `Of` over the samples from `from` to `to` seconds.
fn mean<Of>(trace: scenario::Sample[:], from: f32, to: f32) -> f32 {
    var total: f32 = 0.0;
    var count = 0;
    for s in trace {
        if s.time >= from - 1.0e-4 && s.time <= to + 1.0e-4 {
            total += Of(s);
            count++;
        }
    }
    return total / count as f32;
}

// Whether every number in the sample is finite: a world that has blown up fails this.
fn finite(s: scenario::Sample) -> bool {
    return is_finite(s.at.p.x) && is_finite(s.at.p.y) && is_finite(s.at.p.z)
        && is_finite(s.velocity.x) && is_finite(s.velocity.y) && is_finite(s.velocity.z);
}
