// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the engine does at a given gear and speed, as skelly's driveline works it (vehicleDriveline.ts): its
// torque along the curve, what it drags the wheels back with when the throttle is closed, and the redline
// limiter's share of the drive. Pure functions of the rig's drive and the speeds they are given; the gearbox
// that decides the gear (gearbox.goose) and the car that carries the torque to the wheels (car.goose) call them.

namespace engine;

import math;
import rig;

let RPM_PER_RADIAN_PER_SECOND: f32 = 60.0 / (2.0 * PI as f32);

// The engine's torque at `rpm`, along its curve, held at the curve's ends past them.
fn torque(d: rig::Drive, rpm: f32) -> f32 {
    let first = d.curve[0];
    if rpm <= first.x { return first.y; }
    for i in 1..d.curve.len {
        let a = d.curve[i - 1];
        let b = d.curve[i];
        if rpm <= b.x { return a.y + (b.y - a.y) * (rpm - a.x) / (b.x - a.x); }
    }
    return d.curve[d.curve.len - 1].y;
}

// The revs of the curve's peak torque: where an automatic box's launch holds the engine at the least, so a
// pull-away from a standstill is not at idle's torque.
fn launch_revs(d: rig::Drive) -> f32 {
    var best = d.curve[0];
    for p in d.curve { if p.y > best.y { best = p; } }
    return best.x;
}

// The revs the gearbox's output turning at `shaft` rad/s gives the engine in gear `ratio`, unclamped.
fn turning(ratio: f32, shaft: f32) -> f32 {
    return abs(shaft) * ratio * RPM_PER_RADIAN_PER_SECOND;
}

// The engine's revs with the clutch open: it follows the pedal from idle to the redline.
fn free_revs(d: rig::Drive, throttle: f32) -> f32 {
    return d.idle + abs(throttle) * (d.redline - d.idle);
}

// The engine's revs in gear `ratio` with the clutch closed: the wheels' turning, held between idle and
// redline, and, with the throttle open, held at the launch revs at least.
fn coupled_revs(d: rig::Drive, ratio: f32, shaft: f32, throttle: f32) -> f32 {
    let coupled = clamp(turning(ratio, shaft), d.idle, d.redline);
    return if throttle != 0.0 { min(max(coupled, launch_revs(d)), d.redline) } else { coupled };
}

// The torque at the gearbox's output a fully open throttle gives in gear `ratio` with the output at `shaft`
// rad/s: the curve at the revs the wheels turn the engine at, never below the launch revs.
fn drive_torque(d: rig::Drive, ratio: f32, shaft: f32) -> f32 {
    return torque(d, max(turning(ratio, shaft), launch_revs(d))) * ratio;
}

// What the engine drags the gearbox's output with, signed against its rotation, with a throttle `open` of
// the way: the closed share of the braking torque, over the revs between idle and redline, through the gear.
// None at idle or below it, and none with the output still.
fn braking_torque(d: rig::Drive, open: f32, ratio: f32, shaft: f32) -> f32 {
    let revs = clamp(turning(ratio, shaft), d.idle, d.redline);
    let sign = if shaft > 0.0 { 1.0 } else if shaft < 0.0 { -1.0 } else { 0.0 };
    return -sign * (1.0 - open) * d.braking * (revs - d.idle) / (d.redline - d.idle) * ratio;
}

// The gearbox's output speed at which gear `ratio` has the engine at its redline.
fn redline_speed(d: rig::Drive, ratio: f32) -> f32 {
    return if ratio > 0.0 { d.redline / RPM_PER_RADIAN_PER_SECOND / ratio } else { 0.0 };
}

// The share of the throttle's drive that keeps the engine at or under its redline at the end of the step.
// `raw` is the drive torque at the gearbox's output, `headroom` the output speed left under the redline's in
// the direction of drive, and `free` the inertia the driven wheels give the shaft when nothing holds them
// (the drive is cut as the shaft reaches the headroom within a step). With nothing to drive, no headroom, no
// inertia to push or no step, there is nothing to share, so the share is 0 and no division is made.
fn limiter_share(raw: f32, headroom: f32, free: f32, dt: f32) -> f32 {
    guard raw > 0.0 && headroom > 0.0 && free > 0.0 && dt > 0.0 else { return 0.0; }
    return clamp(headroom * free / (raw * dt), 0.0, 1.0);
}

// The net torque a forward gear `ratio` puts on the gearbox's output under a throttle `open` of the way with
// the output at `shaft` rad/s: the drive the redline limiter passes, less the engine's braking, and never
// below nothing. This is the pull an automatic box weighs a gear by (skelly's `pullIn`).
fn pull(d: rig::Drive, ratio: f32, open: f32, shaft: f32, free: f32, dt: f32) -> f32 {
    let raw = open * drive_torque(d, ratio, shaft);
    let share = limiter_share(raw, redline_speed(d, ratio) - shaft, free, dt);
    return max(0.0, raw * share + braking_torque(d, open, ratio, shaft));
}
