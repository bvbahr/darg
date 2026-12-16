// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// An orbit camera: it looks at a still point from a bearing, an elevation and a distance that the viewer
// turns and zooms, to look a thing over from every side, underneath included. It is render-side and pure
// maths, so it is tested without a window.
//
// The bearing is a turn about up from in front of the subject, along frame::FORWARD, counterclockwise
// seen from above; the elevation is above the ground's plane, and below it under zero. Its limits stop
// short of straight up and down, where the view would have no sideways direction to be built from.

namespace orbit;

import content;
import exception;
import frame;
import json;
import mat;
import math;
import std;
import vec;

struct Tuning {
    distance:          f32,  // metres from the target it starts at
    min_distance:      f32,  // and the nearest and farthest it zooms to
    max_distance:      f32,
    yaw_degrees:       f32,  // the bearing it starts at
    pitch_degrees:     f32,  // the elevation it starts at
    min_pitch_degrees: f32,  // and the lowest and highest it turns to
    max_pitch_degrees: f32,
    degrees_per_pixel: f32,  // how far a drag across the screen turns it
    zoom_per_step:     f32,  // the share of its distance one step of the wheel closes
    fov_degrees:       f32,  // vertical field of view
    near:              f32,  // nearest and farthest drawn distances, metres
    far:               f32,
}

struct Orbit {
    tuning:   Tuning,
    target:   float3,
    yaw:      f32,  // radians
    pitch:    f32,  // radians
    distance: f32,
}

// Straight up or down, which the elevation's limits must stay within.
let STRAIGHT_DEGREES: f32 = 90.0;

let KEYS = ["distance", "min_distance", "max_distance", "yaw_degrees", "pitch_degrees", "min_pitch_degrees",
            "max_pitch_degrees", "degrees_per_pixel", "zoom_per_step", "fov_degrees", "near", "far"];

fn parse_tuning(node: json::Node&, scope: const u8[:]) -> Tuning {
    content::only_keys(node, scope, KEYS);
    let t = Tuning {
        distance:          content::positive(node, scope, "distance"),
        min_distance:      content::positive(node, scope, "min_distance"),
        max_distance:      content::positive(node, scope, "max_distance"),
        yaw_degrees:       content::number(node, scope, "yaw_degrees"),
        pitch_degrees:     content::number(node, scope, "pitch_degrees"),
        min_pitch_degrees: content::between(node, scope, "min_pitch_degrees", -STRAIGHT_DEGREES, STRAIGHT_DEGREES),
        max_pitch_degrees: content::between(node, scope, "max_pitch_degrees", -STRAIGHT_DEGREES, STRAIGHT_DEGREES),
        degrees_per_pixel: content::positive(node, scope, "degrees_per_pixel"),
        zoom_per_step:     content::between(node, scope, "zoom_per_step", 0.0, 1.0),
        fov_degrees:       content::between(node, scope, "fov_degrees", 0.0, 180.0),
        near:              content::positive(node, scope, "near"),
        far:               content::positive(node, scope, "far"),
    };
    guard t.min_distance <= t.distance && t.distance <= t.max_distance else {
        exception::throw(str(scope, "distance must be from ", scope, "min_distance to ", scope, "max_distance"));
    }
    guard t.min_pitch_degrees <= t.pitch_degrees && t.pitch_degrees <= t.max_pitch_degrees else {
        exception::throw(str(scope, "pitch_degrees must be from ", scope, "min_pitch_degrees to ", scope,
                             "max_pitch_degrees"));
    }
    guard t.far > t.near else { exception::throw(str(scope, "far must be beyond ", scope, "near")); }
    return t;
}

// An orbit about `target` where the tuning starts it.
fn create(t: Tuning, target: float3) -> Orbit {
    var o = Orbit { tuning: t, target: target, yaw: 0.0, pitch: 0.0, distance: t.distance };
    aim(o, t.yaw_degrees, t.pitch_degrees);
    return o;
}

// Turns the orbit to a bearing and an elevation, the elevation held within its limits.
fn aim(o: Orbit&, yaw_degrees: f32, pitch_degrees: f32) {
    let t = o.tuning;
    o.yaw = radians(yaw_degrees);
    o.pitch = radians(clamp(pitch_degrees, t.min_pitch_degrees, t.max_pitch_degrees));
}

// Turns the orbit by a drag of `pixels` across the screen: a drag to the right turns the subject to the
// right, and a drag down lifts the eye over it.
fn drag(o: Orbit&, pixels: float2) {
    let step = o.tuning.degrees_per_pixel;
    aim(o, degrees(o.yaw) - pixels.x * step, degrees(o.pitch) + pixels.y * step);
}

// Zooms by `steps` of the wheel, in towards the target for a positive step, within the distance's limits.
fn zoom(o: Orbit&, steps: f32) {
    let t = o.tuning;
    o.distance = clamp(o.distance * pow(1.0 - t.zoom_per_step, steps), t.min_distance, t.max_distance);
}

fn eye(o: Orbit) -> float3 {
    let side = cross(frame::UP, frame::FORWARD);
    let level = frame::FORWARD * cos(o.yaw) + side * sin(o.yaw);
    return o.target + (level * cos(o.pitch) + frame::UP * sin(o.pitch)) * o.distance;
}

// World to clip space for a screen of the given width over height.
fn view_projection(o: Orbit, aspect: f32) -> float4x4 {
    let t = o.tuning;
    let projection = perspective(radians(t.fov_degrees), aspect, t.near, t.far);
    return mul(projection, look_at(eye(o), o.target, frame::UP));
}
