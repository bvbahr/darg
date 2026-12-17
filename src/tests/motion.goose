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

// The horizontal acceleration across the direction of travel, to the left, over the one step from `a` to `b`: the
// centripetal part of a left turn, from the change of the world velocity.
fn across_step(a: scenario::Sample, b: scenario::Sample) -> f32 {
    let accel = float3 { b.velocity.x - a.velocity.x, 0.0, b.velocity.z - a.velocity.z } / (b.time - a.time);
    let mean = float3 { a.velocity.x + b.velocity.x, 0.0, a.velocity.z + b.velocity.z };
    let along = mean / length(mean);
    return dot(accel, float3 { along.z, 0.0, -along.x });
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

// --- measures for the road gates ------------------------------------------------------------------------

// A car held at a speed has kept to it when its planar speed stays within this share of the target.
let HELD_SPEED_TOLERANCE: f32 = 0.02;

// The largest share by which the planar speed strays from `target` over the samples from `from` to `to`
// seconds: a run that holds a speed has it within HELD_SPEED_TOLERANCE, and one that does not fails its gate.
fn speed_error(trace: scenario::Sample[:], target: f32, from: f32, to: f32) -> f32 {
    var worst: f32 = 0.0;
    for s in trace {
        if s.time >= from - 1.0e-4 && s.time <= to + 1.0e-4 {
            worst = max(worst, abs(ground_speed(s) - target) / target);
        }
    }
    return worst;
}

// The car is at rest once its planar speed is under REST_SPEED, held for REST_HELD seconds.
let REST_SPEED: f32 = 0.05;
let REST_HELD:  f32 = 0.5;

// The time the car came to rest, where its speed first fell under REST_SPEED and stayed there for REST_HELD;
// -1 if it never did within the trace.
fn rest_time(trace: scenario::Sample[:]) -> f32 {
    var still_since: f32 = -1.0;
    for sample in trace {
        if ground_speed(sample) >= REST_SPEED { still_since = -1.0; continue; }
        if still_since < 0.0 { still_since = sample.time; }
        if sample.time - still_since >= REST_HELD - 1.0e-4 { return still_since; }
    }
    return -1.0;
}

// The samples up to the first at or after `seconds`, that one included: the run to a time, the rest left off.
fn until(trace: scenario::Sample[:], seconds: f32) -> scenario::Sample[:] {
    for i in trace.len {
        if trace[i].time >= seconds - 1.0e-4 { return trace[..i + 1]; }
    }
    return trace;
}

fn planar_distance(a: scenario::Sample, b: scenario::Sample) -> f32 {
    return length(float3 { b.at.p.x - a.at.p.x, 0.0, b.at.p.z - a.at.p.z });
}

// The length of the path the chassis ran over the ground, from the first sample to the last.
fn path_length(trace: scenario::Sample[:]) -> f32 {
    var total: f32 = 0.0;
    for i in trace.len - 1 { total += planar_distance(trace[i], trace[i + 1]); }
    return total;
}

// The furthest the chassis went to either side of the line it started along, its first sample's forward.
fn lateral_excursion(trace: scenario::Sample[:]) -> f32 {
    let ahead = forward(trace[0].at);
    let left = float3 { ahead.z, 0.0, -ahead.x } / length(float3 { ahead.x, 0.0, ahead.z });
    var worst: f32 = 0.0;
    for s in trace { worst = max(worst, abs(dot(s.at.p - trace[0].at.p, left))); }
    return worst;
}

// An angle brought to between -pi and pi.
fn wrapped(angle: f32) -> f32 {
    var a = angle;
    while a > PI { a -= 2.0 * PI; }
    while a < -PI { a += 2.0 * PI; }
    return a;
}

// The most the heading strays from the first sample's, in radians, over the whole trace.
fn heading_excursion(trace: scenario::Sample[:]) -> f32 {
    let first = heading(trace[0].at);
    var worst: f32 = 0.0;
    for s in trace { worst = max(worst, abs(wrapped(heading(s.at) - first))); }
    return worst;
}

// A wheel is locked while its tread moves along the road at under this share of the planar speed, and is
// only judged while the planar speed is over LOCK_MIN_SPEED m/s.
let LOCKED_SHARE:   f32 = 0.1;
let LOCK_MIN_SPEED: f32 = 2.0;

// How fast wheel `i`'s tread moves along the direction of travel as a share of the planar speed: 1 rolling,
// 0 locked, below 0 spun backwards. `forward` is the sign of the wheel's spin when it rolls forwards.
fn tread_share(r: rig::Rig, s: scenario::Sample, i: i64, forward: f32) -> f32 {
    return forward * s.wheels[i].spin_speed * r.corners[i].tyre.radius / ground_speed(s);
}

// The sign of each wheel's spin when the car rolls forwards, from a sample of it doing so.
fn forward_spins(rolling: scenario::Sample) -> f32[rig::CORNERS] {
    guard ground_speed(rolling) > LOCK_MIN_SPEED else { abort("forward spins are read from a rolling car"); }
    var out: f32[rig::CORNERS] = [1.0; rig::CORNERS];
    for i in rig::CORNERS { out[i] = sign(rolling.wheels[i].spin_speed); }
    return out;
}

// What a run's lock samples say, per wheel: the samples taken (those with the planar speed over
// LOCK_MIN_SPEED), how many of them were locked, when the wheel first locked (-1 never) and the heading's
// size then, in radians.
struct Locks {
    samples:  i64[rig::CORNERS],
    locked:   i64[rig::CORNERS],
    first:    f32[rig::CORNERS],
    headings: f32[rig::CORNERS],
}

// The lock samples of a run that starts rolling forward, each wheel judged on every step above LOCK_MIN_SPEED.
fn lock_samples(r: rig::Rig, trace: scenario::Sample[:]) -> Locks {
    let forward = forward_spins(trace[0]);
    var out = Locks { samples: [0; rig::CORNERS], locked: [0; rig::CORNERS], first: [-1.0; rig::CORNERS],
                      headings: [0.0; rig::CORNERS] };
    for k in 1..trace.len {
        let s = trace[k];
        guard ground_speed(s) > LOCK_MIN_SPEED else { continue; }
        for i in rig::CORNERS {
            out.samples[i]++;
            guard tread_share(r, s, i, forward[i]) < LOCKED_SHARE else { continue; }
            out.locked[i]++;
            if out.first[i] < 0.0 {
                out.first[i] = s.time;
                out.headings[i] = abs(wrapped(heading(s.at) - heading(trace[0].at)));
            }
        }
    }
    return out;
}

// Seconds of lock samples wheel `i` has: each is one step.
fn lock_seconds(trace: scenario::Sample[:], locks: Locks, i: i64) -> f32 {
    return locks.samples[i] * (trace[1].time - trace[0].time);
}

// Wheel `i`'s slip angle: its velocity's angle from where it rolls, in the chassis's plane, to its left
// positive when it moves left. The axle is projected into that plane, so camber leaves the pair square.
fn wheel_slip(s: scenario::Sample, i: i64) -> f32 {
    let up = physics::rotate(s.at.q, frame::UP);
    let axle = physics::rotate(s.wheel_at[i].q, frame::LEFT);
    let across = normalize(axle - up * dot(axle, up));
    let rolls = cross(across, up);
    let v = s.wheel_velocity[i];
    return atan2(dot(v, across), dot(v, rolls));
}

// The front axle's course: the angle of the velocity of the point midway between the front wheels from the
// chassis's forward, in the chassis's plane, left positive. The wheels' hubs stand for the point.
fn front_course(s: scenario::Sample) -> f32 {
    let v = (s.wheel_velocity[rig::FRONT_LEFT] + s.wheel_velocity[rig::FRONT_RIGHT]) * 0.5;
    let up = physics::rotate(s.at.q, frame::UP);
    let planar = v - up * dot(v, up);
    return atan2(dot(planar, physics::rotate(s.at.q, frame::LEFT)), dot(planar, forward(s.at)));
}

// The angle of the centreline wheel the front wheels' own angles come from (rig::steering_angles), left positive:
// they are tangent to circles about one point on the rear axle's line, so the harmonic mean of their tangents is the
// centreline wheel's. The two angles of a car with its wheels straight are 0.
fn centreline_angle(s: scenario::Sample) -> f32 {
    let a = tan(s.wheels[rig::FRONT_LEFT].steering_angle);
    let b = tan(s.wheels[rig::FRONT_RIGHT].steering_angle);
    guard abs(a + b) > 1.0e-9 else { return 0.0; }
    return atan(2.0 * a * b / (a + b));
}

// How long a car took to settle: `settled` is false for a trace that ended first, when `seconds` is not a time but the
// longest the trace could show, and a run so cut off is censored, never an ordinary time.
struct Settling { settled: bool, seconds: f32 }

// The seconds from `from` until the car's |yaw rate| first stays under `rate` for `hold` seconds. The count is of
// samples and so of whole steps.
fn settling(trace: scenario::Sample[:], from: f32, rate: f32, hold: f32) -> Settling {
    var since: f32 = -1.0;
    for s in trace {
        guard s.time >= from - 1.0e-4 else { continue; }
        if abs(yaw_rate(s)) < rate {
            if since < 0.0 { since = s.time; }
            if s.time - since >= hold - 1.0e-4 { return Settling { settled: true, seconds: since - from }; }
        } else {
            since = -1.0;
        }
    }
    return Settling { settled: false, seconds: trace[trace.len - 1].time - from };
}

// The mean of `series` over each sample and the `window` seconds before it, `step` seconds apart: the moving
// mean a noisy measure is read through. A sample early in the series has fewer to average.
fn moving_mean(series: f32[:], window: f32, step: f32) -> f32[>..] {
    let n = max(1, round(window / step) as i64);
    var out:   f32[>..] = [];
    var total: f32      = 0.0;
    for i in series.len {
        total += series[i];
        if i >= n { total -= series[i - n]; }
        out.push(total / min(i + 1, n));
    }
    return out;
}

// Where a sweep's largest |value| fell and whether it counts: only if the series goes on for `hold` seconds
// past it, so that nothing larger can have followed within them (it is the largest of the whole series).
struct Peak { index: i64, value: f32, counts: bool }

fn peak(series: f32[:], step: f32, hold: f32) -> Peak {
    var out = Peak { index: 0, value: 0.0, counts: false };
    for i in series.len {
        if abs(series[i]) > out.value { out = Peak { index: i, value: abs(series[i]), counts: false }; }
    }
    out.counts = (series.len - 1 - out.index) * step >= hold - 1.0e-4;
    return out;
}

// What stops a sweep, in the order it is looked for: the peak confirmed, the wheels at the centreline lock,
// or `limit` seconds run; `Running` while none has.
enum Sweep { Running, Peaked, Locked, TimedOut }

fn sweep_state(series: f32[:], step: f32, hold: f32, at_lock: bool, limit: f32) -> Sweep {
    if series.len > 0 && peak(series, step, hold).counts { return Sweep.Peaked; }
    if at_lock { return Sweep.Locked; }
    // Each value is a completed step, so the series has run `len` steps, not `len - 1`.
    if series.len * step >= limit - 1.0e-4 { return Sweep.TimedOut; }
    return Sweep.Running;
}

// The first index at which |series| reaches `share` of `peak`, or -1 never.
fn first_reaching(series: f32[:], peak: f32, share: f32) -> i64 {
    for i in series.len {
        if abs(series[i]) >= share * peak { return i; }
    }
    return -1;
}

// The plateau of a sweep starts at the first sample reaching PLATEAU_SHARE of the peak.
let PLATEAU_SHARE:     f32 = 0.98;
let PROGRESSION_SHARE: f32 = 0.9;

fn plateau_start(series: f32[:], peak: f32) -> i64 {
    return first_reaching(series, peak, PLATEAU_SHARE);
}

// How gradually the front axle reaches its slip limit: the front slip where the lateral acceleration first
// reaches PROGRESSION_SHARE of its peak, over the front slip at the peak.
fn progression(lateral: f32[:], front_slip: f32[:], peak_index: i64) -> f32 {
    let at = first_reaching(lateral, abs(lateral[peak_index]), PROGRESSION_SHARE);
    return abs(front_slip[at]) / abs(front_slip[peak_index]);
}
