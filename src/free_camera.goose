// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A free camera for looking round the course without a vehicle: it flies, jumps to the course's
// starts and rides along with its targets. It is view state, moved by frame time through its own
// command (free_camera_bindings.goose makes one from devices); it reads the course and the targets'
// drawn poses and never touches the simulation. Pure maths, so it is tested without a window.

namespace free_camera;

import content;
import course;
import exception;
import frame;
import json;
import mat;
import math;
import physics;
import vec;

struct Tuning {
    move_speed:                    f32,    // metres a second it first flies at
    fast_multiplier:               f32,    // how much faster it flies while `fast` is held
    speed_step:                    f32,    // the factor one notch of the wheel changes its speed by
    speed_min:                     f32,    // the slowest and fastest it can be set to fly, metres a second
    speed_max:                     f32,
    look_degrees_per_pixel:        f32,    // turn for a pixel of mouse motion
    stick_look_degrees_per_second: f32,    // turn rate for a stick held fully over
    pitch_limit_degrees:           f32,    // how far it looks up or down; under 90, so it never looks along up
    fov_degrees:                   f32,
    near:                          f32,    // nearest and farthest drawn distances, metres
    far:                           f32,
    start_offset:                  float3, // where it goes to see a start, in the start's frame
}

// What the camera is told in one frame. `move` runs -1 to 1 along right, up and forward; `look` is
// the turn in radians, yaw then pitch, already scaled on the device side.
struct Command {
    move:        float3,
    look:        float2,
    fast:        bool,
    speed_steps: f32,   // notches: +1 a step faster, -1 a step slower
    home:        bool,  // back to the course's camera pose
    next_start:  i64,   // -1, 0 or +1: to the previous or next start
    follow:      i64,   // +1: ride with the next target, after the last none
}

let IDLE = Command { move: float3_0, look: float2_0, fast: false, speed_steps: 0.0, home: false, next_start: 0,
                     follow: 0 };

// Riding with no target.
let NONE = -1;

struct Camera {
    position:  float3,
    yaw:       f32,     // radians about up, from forward
    pitch:     f32,     // radians above level
    speed:     f32,     // metres a second, before `fast`
    start:     i64,     // the start last jumped to, NONE before any
    following: i64,     // the target ridden with, or NONE
    // Riding with a target: the camera's place and yaw in the target's frame.
    offset: float3,
    turn:   f32,
}

fn parse_tuning(node: json::Node&, scope: const u8[:]) -> Tuning {
    content::only_keys(node, scope,
                       ["move_speed", "fast_multiplier", "speed_step", "speed_min", "speed_max",
                        "look_degrees_per_pixel", "stick_look_degrees_per_second", "pitch_limit_degrees",
                        "fov_degrees", "near", "far", "start_offset"]);
    let t = Tuning {
        move_speed:                    content::positive(node, scope, "move_speed"),
        fast_multiplier:               content::positive(node, scope, "fast_multiplier"),
        speed_step:                    content::positive(node, scope, "speed_step"),
        speed_min:                     content::positive(node, scope, "speed_min"),
        speed_max:                     content::positive(node, scope, "speed_max"),
        look_degrees_per_pixel:        content::positive(node, scope, "look_degrees_per_pixel"),
        stick_look_degrees_per_second: content::positive(node, scope, "stick_look_degrees_per_second"),
        pitch_limit_degrees:           content::between(node, scope, "pitch_limit_degrees", 0.0, 90.0),
        fov_degrees:                   content::between(node, scope, "fov_degrees", 0.0, 180.0),
        near:                          content::positive(node, scope, "near"),
        far:                           content::positive(node, scope, "far"),
        start_offset:                  content::vector(node, scope, "start_offset"),
    };
    guard t.speed_step > 1.0 else { exception::throw(str(scope, "speed_step must be above 1")); }
    guard t.speed_min <= t.move_speed && t.move_speed <= t.speed_max else {
        exception::throw(str(scope, "move_speed must be from ", scope, "speed_min to ", scope, "speed_max"));
    }
    guard t.far > t.near else { exception::throw(str(scope, "far must be beyond ", scope, "near")); }
    return t;
}

// A camera at the course's own camera pose.
fn create(t: Tuning, c: const course::Course&) -> Camera {
    var cam = Camera { position: float3_0, yaw: 0.0, pitch: 0.0, speed: t.move_speed, start: NONE, following: NONE,
                       offset: float3_0, turn: 0.0 };
    go_home(cam, t, c);
    return cam;
}

// Moves the camera by one frame of `seconds` under `cmd`. `targets` are the course's targets' poses
// as drawn this frame, in the course's order.
fn advance(cam: Camera&, cmd: Command, seconds: f32, t: Tuning, c: const course::Course&,
           targets: const physics::Transform[:]) {
    if cmd.home {
        go_home(cam, t, c);
    } else if cmd.next_start != 0 && c.starts.len > 0 {
        go_to_start(cam, t, c, cmd.next_start);
    }
    if cmd.follow != 0 { ride_next(cam, targets); }
    if cam.following != NONE { ride(cam, targets[cam.following]); }

    cam.speed = clamp(cam.speed * pow(t.speed_step, cmd.speed_steps), t.speed_min, t.speed_max);
    cam.yaw += cmd.look.x;
    let limit = radians(t.pitch_limit_degrees);
    cam.pitch = clamp(cam.pitch + cmd.look.y, -limit, limit);

    // A diagonal is no faster than a straight line.
    var move = cmd.move;
    if length(move) > 1.0 { move = normalize(move); }
    let rate = cam.speed * (if cmd.fast { t.fast_multiplier } else { 1.0 });
    cam.position += (right(cam) * move.x + frame::UP * move.y + forward(cam) * move.z) * rate * seconds;

    if cam.following != NONE { hold(cam, targets[cam.following]); }
}

// Where the camera looks, at unit length.
fn forward(cam: Camera) -> float3 {
    let level = physics::rotate(physics::quat_axis_angle(frame::UP, cam.yaw), frame::FORWARD);
    return level * cos(cam.pitch) + frame::UP * sin(cam.pitch);
}

// The camera's right, level with the ground.
fn right(cam: Camera) -> float3 {
    return physics::rotate(physics::quat_axis_angle(frame::UP, cam.yaw), frame::RIGHT);
}

// World to clip space for a screen of the given width over height.
fn view_projection(cam: Camera, t: Tuning, aspect: f32) -> float4x4 {
    let projection = perspective(radians(t.fov_degrees), aspect, t.near, t.far);
    return mul(projection, look_at(cam.position, cam.position + forward(cam), frame::UP));
}

fn go_home(cam: Camera&, t: Tuning, c: const course::Course&) {
    cam.position = c.camera.position;
    cam.yaw = c.camera.yaw;
    let limit = radians(t.pitch_limit_degrees);
    cam.pitch = clamp(c.camera.pitch, -limit, limit);
    cam.following = NONE;
}

// To the start `step` places along from the last one, wrapping round; from none, the first or last.
fn go_to_start(cam: Camera&, t: Tuning, c: const course::Course&, step: i64) {
    let n = c.starts.len;
    cam.start = if cam.start == NONE { if step > 0 { 0 } else { n - 1 } } else { ((cam.start + step) % n + n) % n };
    let s = c.starts[cam.start];
    cam.position = s.position + physics::rotate(course::rotation(s), t.start_offset);
    // Looking along the start's heading, down at where the vehicle stands.
    let to_start = s.position - cam.position;
    cam.yaw = s.yaw;
    cam.pitch = atan2(dot(to_start, frame::UP), length(to_start - frame::UP * dot(to_start, frame::UP)));
    cam.following = NONE;
}

// The next target to ride with, and after the last none.
fn ride_next(cam: Camera&, targets: const physics::Transform[:]) {
    cam.following = if cam.following + 1 < targets.len { cam.following + 1 } else { NONE };
    if cam.following != NONE { hold(cam, targets[cam.following]); }
}

// Puts the camera at its place in the target's frame.
fn ride(cam: Camera&, target: physics::Transform) {
    cam.position = physics::transform_point(target, cam.offset);
    cam.yaw = heading(target) + cam.turn;
}

// Takes the camera's place in the target's frame from where it is.
fn hold(cam: Camera&, target: physics::Transform) {
    cam.offset = physics::inv_transform_point(target, cam.position);
    cam.turn = cam.yaw - heading(target);
}

// A pose's turn about up from forward, in radians.
fn heading(pose: physics::Transform) -> f32 {
    let f = physics::rotate(pose.q, frame::FORWARD);
    return atan2(dot(f, -frame::RIGHT), dot(f, frame::FORWARD));
}
