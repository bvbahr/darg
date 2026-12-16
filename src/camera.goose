// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A follow camera: it sits behind a subject and above it, along the subject's heading, and eases
// towards that place over time. It is render-side state, moved by frame time; nothing in it reaches
// the simulation. Pure maths, so it is tested without a window.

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
    distance:    f32,  // metres behind the subject, along the ground
    height:      f32,  // metres above it
    fov_degrees: f32,  // vertical field of view
    smoothing:   f32,  // seconds for the camera to close most of the way to its place (a time constant)
    near:        f32,  // nearest and farthest drawn distances, metres
    far:         f32,
}

struct Camera {
    tuning:  Tuning,
    heading: float3,  // the subject's forward flattened onto the ground, at unit length
    eye:     float3,
    target:  float3,
}

// A degenerate limit: a forward that lies within this of vertical, flattened, is too short to
// steer by, so the camera keeps the heading it had.
let MIN_FLAT_FORWARD: f32 = 0.1;

fn parse_tuning(node: json::Node&, scope: const u8[:]) -> Tuning {
    content::only_keys(node, scope, ["distance", "height", "fov_degrees", "smoothing", "near", "far"]);
    let t = Tuning {
        distance:    content::positive(node, scope, "distance"),
        height:      content::number(node, scope, "height"),
        fov_degrees: content::between(node, scope, "fov_degrees", 0.0, 180.0),
        smoothing:   content::positive(node, scope, "smoothing"),
        near:        content::positive(node, scope, "near"),
        far:         content::positive(node, scope, "far"),
    };
    guard t.far > t.near else { exception::throw(str(scope, "far must be beyond ", scope, "near")); }
    return t;
}

// A camera already at its place behind `subject`.
fn create(t: Tuning, subject: physics::Transform) -> Camera {
    var c = Camera { tuning: t, heading: frame::FORWARD, eye: subject.p, target: subject.p };
    aim(c, subject);
    c.eye = place(c);
    return c;
}

// Eases the camera towards its place behind `subject` over a frame of `seconds`, by the same share
// for the same time at any frame rate.
fn follow(c: Camera&, subject: physics::Transform, seconds: f32) {
    aim(c, subject);
    let share = 1.0 - exp(-seconds / c.tuning.smoothing);
    c.eye = lerp(c.eye, place(c), share);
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
