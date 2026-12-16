// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A follow camera: it sits behind a subject and above it, along the subject's heading, and eases
// towards that place over time. It is render-side state, moved by frame time; nothing in it reaches
// the simulation. Pure maths, so it is tested without a window.
//
// It eases around the subject, not in a straight line: its bearing turns, and its distance along the
// ground and its height close, each on their own. A straight line from behind to in front of a
// subject that turned round passes over it, where the view looks straight down along up and has no
// sideways direction to be built from.

namespace camera;

import content;
import exception;
import frame;
import json;
import mat;
import math;
import physics;
import vec;

struct Tuning {
    distance:     f32,  // metres behind the subject, along the ground
    min_distance: f32,  // metres along the ground the camera keeps from the subject, however it moves
    height:       f32,  // metres above it
    fov_degrees:  f32,  // vertical field of view
    smoothing:    f32,  // seconds for the camera to close most of the way to its place (a time constant)
    near:         f32,  // nearest and farthest drawn distances, metres
    far:          f32,
}

struct Camera {
    tuning:  Tuning,
    heading: float3,  // the subject's forward flattened onto the ground, at unit length
    bearing: float3,  // from the target towards the eye along the ground, at unit length
    eye:     float3,
    target:  float3,
}

// A degenerate limit: a forward that lies within this of vertical, flattened, is too short to
// steer by, so the camera keeps the heading it had.
let MIN_FLAT_FORWARD: f32 = 0.1;

fn parse_tuning(node: json::Node&, scope: const u8[:]) -> Tuning {
    content::only_keys(node, scope,
                       ["distance", "min_distance", "height", "fov_degrees", "smoothing", "near", "far"]);
    let t = Tuning {
        distance:     content::positive(node, scope, "distance"),
        min_distance: content::positive(node, scope, "min_distance"),
        height:       content::number(node, scope, "height"),
        fov_degrees:  content::between(node, scope, "fov_degrees", 0.0, 180.0),
        smoothing:    content::positive(node, scope, "smoothing"),
        near:         content::positive(node, scope, "near"),
        far:          content::positive(node, scope, "far"),
    };
    guard t.min_distance <= t.distance else {
        exception::throw(str(scope, "min_distance must not be beyond ", scope, "distance"));
    }
    guard t.far > t.near else { exception::throw(str(scope, "far must be beyond ", scope, "near")); }
    return t;
}

// A camera already at its place behind `subject`.
fn create(t: Tuning, subject: physics::Transform) -> Camera {
    var c = Camera { tuning: t, heading: frame::FORWARD, bearing: -frame::FORWARD, eye: subject.p,
                     target: subject.p };
    aim(c, subject);
    c.bearing = -c.heading;
    c.eye = place(c);
    return c;
}

// Eases the camera towards its place behind `subject` over a frame of `seconds`, by the same share
// for the same time at any frame rate. The eye stays where it was while the subject moves, so the
// camera trails a moving subject.
fn follow(c: Camera&, subject: physics::Transform, seconds: f32) {
    aim(c, subject);
    let t = c.tuning;
    let share = 1.0 - exp(-seconds / t.smoothing);

    let offset = c.eye - c.target;
    let rise = dot(offset, frame::UP);
    let flat = offset - frame::UP * rise;
    let reach = length(flat);
    // Straight over the target the eye has no bearing of its own, so it keeps the one it had.
    if reach > 0.0 { c.bearing = flat / reach; }

    c.bearing = turned_towards(c.bearing, -c.heading, share);
    let eased_reach = max(lerp(reach, t.distance, share), t.min_distance);
    c.eye = c.target + c.bearing * eased_reach + frame::UP * lerp(rise, t.height, share);
}

// World to clip space for a screen of the given width over height.
fn view_projection(c: Camera, aspect: f32) -> float4x4 {
    let t = c.tuning;
    let projection = perspective(radians(t.fov_degrees), aspect, t.near, t.far);
    return mul(projection, look_at(c.eye, c.target, frame::UP));
}

fn aim(c: Camera&, subject: physics::Transform) {
    c.target = subject.p;
    let forward = physics::rotate(subject.q, frame::FORWARD);
    let flat = forward - frame::UP * dot(forward, frame::UP);
    if length(flat) >= MIN_FLAT_FORWARD { c.heading = normalize(flat); }
}

// Where the camera rests: behind the target along its heading, and above it.
fn place(c: Camera) -> float3 {
    return c.target - c.heading * c.tuning.distance + frame::UP * c.tuning.height;
}

// `from` turned about up by `share` of its angle to `to`, both on the ground at unit length. Facing
// exactly away, it turns one way consistently rather than through the middle.
fn turned_towards(from: float3, to: float3, share: f32) -> float3 {
    let angle = atan2(dot(cross(from, to), frame::UP), dot(from, to));
    return physics::rotate(physics::quat_axis_angle(frame::UP, angle * share), from);
}
