// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A scripted target's path: waypoints run at set speeds. Its pose is a closed form of the simulation's
// step count, never a sum of steps, so it cannot drift and a replay with no commands reproduces it
// exactly. The simulation moves a kinematic body to it (sim.goose); nothing here reads a device or a
// clock.

namespace target;

import frame;
import math;
import physics;
import vec;

// The most waypoints a path holds: enough to script any of the course's runs by hand.
let MAX_WAYPOINTS = 64;

// How a target runs its waypoints: stopping at the last, from the last back to the first again and
// again, or to the last and back along the same segments.
enum Mode { Once, Loop, Pingpong }

// A point of the path, and the speed in metres per second from it to the next.
struct Waypoint { position: float3, speed: f32 }

// At least two waypoints, and no segment of zero length (course_load.goose refuses either).
struct Path { mode: Mode, waypoints: Waypoint[..MAX_WAYPOINTS] }

// The most a target turns in one step: half of Box3D's cap on a body's rotation per step
// (B3_MAX_ROTATION, a quarter turn of pi), so the kinematic body always reaches its path's heading
// and f32 rounding never meets the cap.
let TURN_PER_STEP: f64 = PI / 8.0;

// One move of a run: along a segment between two waypoints, either way.
struct Move { from: float3, to: float3, seconds: f64 }

// The pose after `tick` steps of `step_hz`. A run is its moves one after another, each heading along
// its segment, and between two moves the target stands at the waypoint and turns from the one's
// heading to the next's at TURN_PER_STEP, the shorter way round. A loop or a pingpong also turns
// after its last move, to set out again.
fn pose_at(path: const Path&, tick: i64, step_hz: i64) -> physics::Transform {
    let count = move_count(path);
    var t = tick as f64 / step_hz;
    if path.mode == Mode.Once {
        t = min(t, period(path, step_hz));
    } else {
        t = t % period(path, step_hz);
    }
    for m in count {
        let move = move_of(path, m);
        let last = m == count - 1 && path.mode == Mode.Once;
        guard t > move.seconds && !last else {
            let share = min(t / move.seconds, 1.0) as f32;
            return physics::Transform { p: lerp(move.from, move.to, share), q: heading_rotation(yaw(move)) };
        }
        t -= move.seconds;
        guard !last else { break; }
        let turn = turn_after(path, m);
        let seconds = turn_seconds(turn, step_hz);
        guard t > seconds else {
            let share = if seconds > 0.0 { t / seconds } else { 1.0 };
            return physics::Transform { p: move.to, q: heading_rotation(yaw(move) + turn * share) };
        }
        t -= seconds;
    }
    // Only a loop or a pingpong whose time rounds to its period reaches here: the next run's start.
    let first = move_of(path, 0);
    return physics::Transform { p: first.from, q: heading_rotation(yaw(first)) };
}

// Seconds for one run of the path: its moves and the turns between them.
fn period(path: const Path&, step_hz: i64) -> f64 {
    let count = move_count(path);
    var total = 0.0;
    for m in count {
        total += move_of(path, m).seconds;
        if m < count - 1 || path.mode != Mode.Once { total += turn_seconds(turn_after(path, m), step_hz); }
    }
    return total;
}

// The turn about up that brings frame::FORWARD round to `yaw` radians, positive to the left.
fn heading_rotation(yaw: f64) -> physics::Quat {
    return physics::quat_axis_angle(frame::UP, yaw as f32);
}

// A move's heading as a yaw, positive to the left of frame::FORWARD.
fn yaw(move: Move) -> f64 {
    let direction = move.to - move.from;
    return atan2(dot(direction, -frame::RIGHT), dot(direction, frame::FORWARD)) as f64;
}

// The moves of one run: each segment once for once and loop, out and back for pingpong.
fn move_count(path: const Path&) -> i64 {
    let n = path.waypoints.len;
    return match path.mode { Once => n - 1, Loop => n, Pingpong => 2 * (n - 1) };
}

fn move_of(path: const Path&, m: i64) -> Move {
    let n = path.waypoints.len;
    let out = path.mode != Mode.Pingpong || m < n - 1;
    let segment = if out { m } else { 2 * (n - 1) - 1 - m };
    let from = path.waypoints[segment];
    let to = path.waypoints[(segment + 1) % n];
    let seconds = length(to.position - from.position) as f64 / from.speed;
    return if out { Move { from: from.position, to: to.position, seconds: seconds } }
           else { Move { from: to.position, to: from.position, seconds: seconds } };
}

// The turn in radians from move `m`'s heading to the next move's, in (-pi, pi].
fn turn_after(path: const Path&, m: i64) -> f64 {
    var turn = yaw(move_of(path, (m + 1) % move_count(path))) - yaw(move_of(path, m));
    while turn > PI { turn -= 2.0 * PI; }
    while turn <= -PI { turn += 2.0 * PI; }
    return turn;
}

fn turn_seconds(turn: f64, step_hz: i64) -> f64 {
    return abs(turn) / (TURN_PER_STEP * step_hz);
}
