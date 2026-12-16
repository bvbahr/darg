// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a chassis transform and velocity say about how the car moves, in the car's own terms. Angles are
// radians; a left turn is positive yaw, nose up is positive pitch, and a left side raised is positive roll.

namespace motion;

import frame;
import mass;
import math;
import physics;
import rig;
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

// How fast the chassis moves over the ground, whichever way it points.
fn ground_speed(s: scenario::Sample) -> f32 {
    return length(float3 { s.velocity.x, 0.0, s.velocity.z });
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

// An angle in radians as degrees.
fn degrees(radians: f32) -> f32 {
    return radians * 180.0 / PI;
}

// Whether every sample of the trace is finite.
fn all_finite(trace: scenario::Sample[:]) -> bool {
    for sample in trace { if !finite(sample) { return false; } }
    return true;
}

// Corner `n` (0 to 7) of box `b` of the chassis, in the world.
fn box_corner(b: mass::Box, n: i64, at: physics::Transform) -> float3 {
    let local = float3 { if n & 1 != 0 { b.max.x } else { b.min.x },
                         if n & 2 != 0 { b.max.y } else { b.min.y },
                         if n & 4 != 0 { b.max.z } else { b.min.z } };
    return physics::transform_point(at, local);
}

// The lowest the chassis's boxes get above level ground at y = 0, as the car pitches and rolls.
fn chassis_clearance(boxes: const mass::Box[:], sample: scenario::Sample) -> f32 {
    var out: f32 = INF;
    for b in boxes { for n in 8 { out = min(out, box_corner(b, n, sample.at).y); } }
    return out;
}

// The furthest forward, along the world's z, the chassis's boxes reach.
fn chassis_front(boxes: const mass::Box[:], sample: scenario::Sample) -> f32 {
    var out: f32 = -INF;
    for b in boxes { for n in 8 { out = max(out, box_corner(b, n, sample.at).z); } }
    return out;
}

// The deepest a wheel's sphere of `radius` at `hub` (world) is inside any of the chassis's boxes:
// positive when it overlaps one, which only the joint's filter keeps from being a contact.
fn depth_in_chassis(boxes: const mass::Box[:], sample: scenario::Sample, hub: float3, radius: f32) -> f32 {
    let local = physics::inv_transform_point(sample.at, hub);
    var out: f32 = -INF;
    for b in boxes { out = max(out, sphere_depth_in_box((b.min + b.max) * 0.5, (b.max - b.min) * 0.5, local, radius)); }
    return out;
}

fn finite3(v: float3) -> bool {
    return is_finite(v.x) && is_finite(v.y) && is_finite(v.z);
}

fn finite_at(t: physics::Transform) -> bool {
    return finite3(t.p) && is_finite(t.q.x) && is_finite(t.q.y) && is_finite(t.q.z) && is_finite(t.q.w);
}

// Whether every number in the sample is finite, the chassis' and each wheel's: a world that has blown up
// fails this.
fn finite(s: scenario::Sample) -> bool {
    var ok = finite_at(s.at) && finite3(s.velocity) && finite3(s.spin);
    for i in 4 {
        let w = s.wheels[i];
        ok = ok && finite_at(s.wheel_at[i]) && finite3(s.wheel_velocity[i]) && finite3(s.wheel_spin[i])
            && finite3(w.hub) && finite3(w.friction_force) && is_finite(w.travel) && is_finite(w.spin_speed)
            && is_finite(w.steering_angle) && is_finite(w.normal_force) && is_finite(w.linear_separation)
            && is_finite(w.angular_separation);
    }
    return ok;
}

// The angle in degrees between the chassis' up and the world's, so an upside-down car reads 180.
fn lean_degrees(at: physics::Transform) -> f32 {
    return acos(clamp(physics::rotate(at.q, frame::UP).y, -1.0, 1.0)) * 180.0 / PI;
}

// The horizontal acceleration of the chassis over a window, from the change of its world velocity at each
// step, split at each step by that step's own axes and then averaged: `along` the travel direction, `across` it to
// the left (the centripetal part of a left turn), and `chassis_lateral` along the chassis' own left.
// Splitting the window's net change by one direction would bias a turn; braking shows only in `along`.
struct Acceleration { along: f32, across: f32, chassis_lateral: f32, steps: i64 }

fn mean_acceleration(trace: scenario::Sample[:], from: f32, to: f32) -> Acceleration {
    var sum = Acceleration { along: 0.0, across: 0.0, chassis_lateral: 0.0, steps: 0 };
    for i in trace.len - 1 {
        let a = trace[i];
        let b = trace[i + 1];
        if a.time < from - 1.0e-4 || b.time > to + 1.0e-4 { continue; }
        let accel = float3 { b.velocity.x - a.velocity.x, 0.0, b.velocity.z - a.velocity.z } / (b.time - a.time);
        let mean = float3 { a.velocity.x + b.velocity.x, 0.0, a.velocity.z + b.velocity.z };
        let along = mean / length(mean);
        let left = float3 { along.z, 0.0, -along.x };
        let mid = (physics::rotate(a.at.q, frame::LEFT) + physics::rotate(b.at.q, frame::LEFT)) * 0.5;
        sum.along += dot(accel, along);
        sum.across += dot(accel, left);
        sum.chassis_lateral += dot(accel, mid);
        sum.steps++;
    }
    let n = sum.steps as f32;
    return Acceleration { along: sum.along / n, across: sum.across / n, chassis_lateral: sum.chassis_lateral / n, steps: sum.steps };
}

// The curvature the car travels on over the samples: the heading's turn over the distance covered over
// the ground, so a slide's real path counts, not what the car points at.
fn path_curvature(trace: scenario::Sample[:], from: f32, to: f32) -> f32 {
    let a = at_time(trace, from);
    let b = at_time(trace, to);
    var turned = atan2(b.velocity.x, b.velocity.z) - atan2(a.velocity.x, a.velocity.z);
    if turned > PI { turned -= 2.0 * PI; }
    if turned < -PI { turned += 2.0 * PI; }
    var distance: f32 = 0.0;
    for i in trace.len - 1 {
        if trace[i].time >= from - 1.0e-4 && trace[i + 1].time <= to + 1.0e-4 {
            distance += length(float3 { trace[i + 1].at.p.x - trace[i].at.p.x, 0.0, trace[i + 1].at.p.z - trace[i].at.p.z });
        }
    }
    return turned / distance;
}

// How far a sphere's surface is inside an axis-aligned box: positive when the centre is within a radius
// of it, and the depth of the centre when it is inside.
fn sphere_depth_in_box(box_centre: float3, half: float3, point: float3, radius: f32) -> f32 {
    let off = float3 { abs(point.x - box_centre.x) - half.x, abs(point.y - box_centre.y) - half.y, abs(point.z - box_centre.z) - half.z };
    let outside = length(float3 { max(off.x, 0.0), max(off.y, 0.0), max(off.z, 0.0) });
    let inside = min(max(off.x, max(off.y, off.z)), 0.0);
    return radius - (outside + inside);
}

// The largest steering angle either rear wheel reaches over the trace, in degrees: the rear axle's lock is
// a soft constraint at a zero limit, so how far it gives is measured, not assumed.
fn rear_steering_error(trace: scenario::Sample[:]) -> f32 {
    var worst: f32 = 0.0;
    for sample in trace {
        worst = max(worst, abs(sample.wheels[rig::REAR_LEFT].steering_angle));
        worst = max(worst, abs(sample.wheels[rig::REAR_RIGHT].steering_angle));
    }
    return worst * 180.0 / PI;
}
