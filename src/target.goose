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

// The pose after `tick` steps of `step_hz`: on the segment the elapsed time has reached, heading
// along it (reversed on the way back). A turn at a waypoint is instant.
fn pose_at(path: const Path&, tick: i64, step_hz: i64) -> physics::Transform {
    let total = period(path);
    var t = tick as f64 / step_hz;
    var backwards = false;
    match path.mode {
        Once => { t = min(t, total); },
        Loop => { t = t % total; },
        Pingpong => {
            t = t % (2.0 * total);
            if t > total {
                t = 2.0 * total - t;
                backwards = true;
            }
        },
    }
    let last = segment_count(path) - 1;
    var i = 0;
    while i < last && t > duration(path, i) {
        t -= duration(path, i);
        i++;
    }
    let from = path.waypoints[i].position;
    let to = path.waypoints[(i + 1) % path.waypoints.len].position;
    let share = min(t / duration(path, i), 1.0) as f32;
    var heading = to - from;
    if backwards { heading = -heading; }
    return physics::Transform { p: lerp(from, to, share), q: heading_rotation(heading) };
}

// Seconds for one run of the path: to the last waypoint, or round to the first for a loop.
fn period(path: const Path&) -> f64 {
    var total = 0.0;
    for i in segment_count(path) { total += duration(path, i); }
    return total;
}

// The turn about up that brings frame::FORWARD round to `direction` seen from above.
fn heading_rotation(direction: float3) -> physics::Quat {
    return physics::quat_axis_angle(frame::UP, atan2(dot(direction, -frame::RIGHT), dot(direction, frame::FORWARD)));
}

fn segment_count(path: const Path&) -> i64 {
    return match path.mode { Loop => path.waypoints.len, _ => path.waypoints.len - 1 };
}

// Seconds from waypoint `i` to the next.
fn duration(path: const Path&, i: i64) -> f64 {
    let from = path.waypoints[i];
    let to = path.waypoints[(i + 1) % path.waypoints.len];
    return length(to.position - from.position) as f64 / from.speed;
}
