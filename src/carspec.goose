// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A car's physical description as content: the chassis, the tyre, where the axles are, the ride, the
// steering and the driveline, checked as content.goose checks every document. A car is plain data, so a
// car is one file and the vehicle code (car.goose) never names a figure. Every section carries a
// `source` note saying where its numbers come from.

namespace carspec;

import content;
import exception;
import json;
import wheel;

struct Chassis {
    mass:          f32,
    center:        float3, // of mass, in the chassis frame; its origin is on the ground between the axles
    inertia:       float3, // about the centre: pitch (x), yaw (y), roll (z)
    friction:      f32,
    tub:           float3, // half extents of the body shape
    tub_position:  float3,
    fender:        float3, // half extents of the probe above each wheel
    fender_x:      f32,
    fender_height: f32,
}

// An axle: where it is along the car, and what its wheels brake with, each.
struct Axle { z: f32, pedal_brake_torque: f32, handbrake_torque: f32 }

// The ride a driver feels: body frequency and damping ratio, and the travel above and below static.
struct Ride { body_hertz: f32, damping_ratio: f32, droop: f32, bump: f32 }

// `centre_lock` is the angle of the wheel on the car's centreline at full lock, from which Ackermann gives
// each front wheel's; `limit` stops a wheel past its own.
struct Steering { hertz: f32, damping_ratio: f32, max_torque: f32, limit: f32, centre_lock: f32 }

// Every wheel drives with the same torque, as an open differential does; the spin target is a speed it
// never reaches, so the torque is the limit.
struct Drive { torque_per_wheel: f32, target_speed: f32 }

struct Spec {
    chassis:    Chassis,
    tyre:       wheel::Tyre,
    half_track: f32,
    front:      Axle,  // the steered axle
    rear:       Axle,
    ride:       Ride,
    steering:   Steering,
    drive:      Drive,
    hold:       wheel::Hold,
}

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Spec, u8[] {
    return content::read<Spec>("car", path, parse);
}

// Validates `text` as a car document. The error is empty on success.
fn load(text: u8[:]) -> Spec, u8[] {
    return content::load<Spec>("car", text, parse);
}

fn parse(root: json::Node&) -> Spec {
    content::only_keys(root, "", ["chassis", "tyre", "axles", "ride", "steering", "drive", "hold"]);
    let axles .= content::object(root, "", "axles");
    content::only_keys(axles, "axles.", ["source", "half_track", "front", "rear"]);
    note(axles, "axles.", "source");
    let half_track = content::positive(axles, "axles.", "half_track");
    let front = parse_axle(content::object(axles, "axles.", "front"), "axles.front.");
    let rear = parse_axle(content::object(axles, "axles.", "rear"), "axles.rear.");
    guard front.z > rear.z else { exception::throw("axles.front.z must be ahead of axles.rear.z"); }
    let chassis = parse_chassis(content::object(root, "", "chassis"), "chassis.");
    guard chassis.center.z < front.z && chassis.center.z > rear.z else {
        exception::throw("chassis.center.z must lie between the axles");
    }
    let steering = parse_steering(content::object(root, "", "steering"), "steering.");
    let turn = tan(steering.centre_lock);
    guard turn * half_track < front.z - rear.z else { exception::throw("steering.centre_lock_radians turns the car about a point inside its track"); }
    let inner, _ = steering_angles(front.z - rear.z, half_track, turn);
    guard inner <= steering.limit else { exception::throw("steering.limit_degrees must not stop the inner wheel short of centre_lock_radians' Ackermann angle"); }
    return Spec {
        chassis:    chassis,
        tyre:       parse_tyre(content::object(root, "", "tyre"), "tyre."),
        half_track: half_track,
        front:      front,
        rear:       rear,
        ride:       parse_ride(content::object(root, "", "ride"), "ride."),
        steering:   steering,
        drive:      parse_drive(content::object(root, "", "drive"), "drive."),
        hold:       parse_hold(content::object(root, "", "hold"), "hold."),
    };
}

// The angles of the inner and the outer front wheel, Ackermann: both tangent to circles about one point on
// the rear axle's line. `turn` is the tangent of the centreline wheel's angle.
fn steering_angles(wheelbase: f32, half_track: f32, turn: f32) -> f32, f32 {
    let inner = atan(wheelbase * turn / (wheelbase - half_track * turn));
    let outer = atan(wheelbase * turn / (wheelbase + half_track * turn));
    return inner, outer;
}

// --- checks only a car's document uses --------------------------------------------------------------
// They sit here and not in content.goose: `goose check` treats every function of an imported module as a
// root, and one that throws needs a loader that calls it, which only a car's does. They move to
// content.goose when the game itself loads a car.

// A note that says where a section's numbers come from: required, so no number is anonymous, and kept
// by nothing.
fn note(parent: json::Node&, scope: const u8[:], key: const u8[:]) {
    let text, ok = json::as_string(content::member(parent, scope, key));
    guard ok && text.len > 0 else { exception::throw(str(scope, key, " must be a text that says where the numbers come from")); }
}

// An angle given in degrees, from 0 up to but not including `limit` degrees, as radians.
fn degrees(parent: json::Node&, scope: const u8[:], key: const u8[:], limit: f32) -> f32 {
    let value = content::number(parent, scope, key);
    guard value > 0.0 && value < limit else {
        exception::throw(str(scope, key, " must be between 0 and ", limit, " degrees, got ", value));
    }
    return radians(value);
}

fn parse_chassis(c: json::Node&, scope: const u8[:]) -> Chassis {
    content::only_keys(c, scope, ["source", "mass", "center", "inertia", "friction", "tub", "tub_position",
                                  "fender", "fender_x", "fender_height"]);
    note(c, scope, "source");
    let center = content::vector(c, scope, "center");
    guard center.x == 0.0 else { exception::throw(str(scope, "center.x must be 0: the car is the same left and right")); }
    return Chassis {
        mass:          content::positive(c, scope, "mass"),
        center:        center,
        inertia:       content::positive_vector(c, scope, "inertia"),
        friction:      content::non_negative(c, scope, "friction"),
        tub:           content::positive_vector(c, scope, "tub"),
        tub_position:  content::vector(c, scope, "tub_position"),
        fender:        content::positive_vector(c, scope, "fender"),
        fender_x:      content::positive(c, scope, "fender_x"),
        fender_height: content::positive(c, scope, "fender_height"),
    };
}

fn parse_tyre(t: json::Node&, scope: const u8[:]) -> wheel::Tyre {
    content::only_keys(t, scope, ["source", "mass", "inertia", "radius", "width", "friction", "rolling_resistance", "sides"]);
    note(t, scope, "source");
    let sides = content::integer(t, scope, "sides");
    guard sides == 0 || (sides >= 3 && sides <= wheel::MAX_SIDES) else {
        exception::throw(str(scope, "sides must be 0 for a sphere or from 3 to ", wheel::MAX_SIDES, ", got ", sides));
    }
    return wheel::Tyre {
        mass:               content::positive(t, scope, "mass"),
        inertia:            content::positive_vector(t, scope, "inertia"),
        radius:             content::positive(t, scope, "radius"),
        width:              content::positive(t, scope, "width"),
        friction:           content::non_negative(t, scope, "friction"),
        rolling_resistance: content::non_negative(t, scope, "rolling_resistance"),
        sides:              sides,
    };
}

fn parse_axle(a: json::Node&, scope: const u8[:]) -> Axle {
    content::only_keys(a, scope, ["z", "pedal_brake_torque", "handbrake_torque"]);
    return Axle {
        z:                  content::number(a, scope, "z"),
        pedal_brake_torque: content::non_negative(a, scope, "pedal_brake_torque"),
        handbrake_torque:   content::non_negative(a, scope, "handbrake_torque"),
    };
}

fn parse_ride(r: json::Node&, scope: const u8[:]) -> Ride {
    content::only_keys(r, scope, ["source", "body_hertz", "damping_ratio", "droop", "bump"]);
    note(r, scope, "source");
    return Ride {
        body_hertz:    content::positive(r, scope, "body_hertz"),
        damping_ratio: content::positive(r, scope, "damping_ratio"),
        droop:         content::positive(r, scope, "droop"),
        bump:          content::positive(r, scope, "bump"),
    };
}

// A wheel steers about up, so a lock of a quarter turn or more is not a lock.
let MAX_STEERING_DEGREES: f32 = 90.0;

fn parse_steering(s: json::Node&, scope: const u8[:]) -> Steering {
    content::only_keys(s, scope, ["source", "hertz", "damping_ratio", "max_torque", "limit_degrees", "centre_lock_radians"]);
    note(s, scope, "source");
    let limit = degrees(s, scope, "limit_degrees", MAX_STEERING_DEGREES);
    let centre_lock = content::positive(s, scope, "centre_lock_radians");
    guard centre_lock < radians(MAX_STEERING_DEGREES) else {
        exception::throw(str(scope, "centre_lock_radians must be under a quarter turn, got ", centre_lock));
    }
    return Steering {
        hertz:         content::positive(s, scope, "hertz"),
        damping_ratio: content::positive(s, scope, "damping_ratio"),
        max_torque:    content::positive(s, scope, "max_torque"),
        limit:         limit,
        centre_lock:   centre_lock,
    };
}

fn parse_drive(d: json::Node&, scope: const u8[:]) -> Drive {
    content::only_keys(d, scope, ["source", "torque_per_wheel", "target_speed"]);
    note(d, scope, "source");
    return Drive {
        torque_per_wheel: content::non_negative(d, scope, "torque_per_wheel"),
        target_speed:     content::positive(d, scope, "target_speed"),
    };
}

fn parse_hold(h: json::Node&, scope: const u8[:]) -> wheel::Hold {
    content::only_keys(h, scope, ["source", "hertz", "damping_ratio"]);
    note(h, scope, "source");
    return wheel::Hold {
        hertz:         content::positive(h, scope, "hertz"),
        damping_ratio: content::positive(h, scope, "damping_ratio"),
    };
}
