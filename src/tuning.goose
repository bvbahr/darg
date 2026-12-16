// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The designer-facing numbers of the simulation, loaded from validated JSON (content/tuning.json).
// The loader names the offending key and refuses the whole file: there is no default to fall back
// on, so a mistake is an error at load and never a quietly different game.

namespace tuning;

import json;
import math;
import os;
import std;

struct Ground { half_extents: float3, friction: f32 }

struct Box { half_extents: float3, density: f32, friction: f32, spawn: float3, push_force: f32 }

struct Input { stick_deadzone: f32 }

struct Tuning { step_hz: i64, gravity: float3, ground: Ground, box: Box, input: Input }

// The fastest fixed step the simulation accepts: past it a frame could not hold a single step.
let MAX_STEP_HZ = 1000;

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Tuning, u8[] {
    var text: u8[>..] = [];
    guard read_file(path, text) else { return Tuning { .. }, str("tuning: cannot read ", path); }
    return load(text);
}

// Validates `text` as a tuning document. The error is empty on success.
fn load(text: u8[:]) -> Tuning, u8[] {
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { return Tuning { .. }, str("tuning: ", err); }
    return parse_tuning(root), "";
}

fn parse_tuning(root: json::Node&) -> Tuning {
    only_keys(root, "", ["step_hz", "gravity", "ground", "box", "input"]);
    let step_hz = integer(root, "", "step_hz");
    if step_hz < 1 || step_hz > MAX_STEP_HZ {
        fail(str("step_hz must be from 1 to ", MAX_STEP_HZ, ", got ", step_hz));
    }
    let ground .= object(root, "", "ground");
    only_keys(ground, "ground.", ["half_extents", "friction"]);
    let box .= object(root, "", "box");
    only_keys(box, "box.", ["half_extents", "density", "friction", "spawn", "push_force"]);
    let input .= object(root, "", "input");
    only_keys(input, "input.", ["stick_deadzone"]);
    return Tuning {
        step_hz: step_hz,
        gravity: vector(root, "", "gravity"),
        ground: Ground {
            half_extents: positive_vector(ground, "ground.", "half_extents"),
            friction:     non_negative(ground, "ground.", "friction"),
        },
        box: Box {
            half_extents: positive_vector(box, "box.", "half_extents"),
            density:      positive(box, "box.", "density"),
            friction:     non_negative(box, "box.", "friction"),
            spawn:        vector(box, "box.", "spawn"),
            push_force:   non_negative(box, "box.", "push_force"),
        },
        input: Input { stick_deadzone: fraction(input, "input.", "stick_deadzone") },
    };
}

// --- the checks every value goes through ---------------------------------------------------------

// Every failure leaves `load` through here, so a bad file yields one message and no partial result.
fn fail(message: const u8[:]) {
    return Tuning { .. }, str("tuning: ", message) from load;
}

fn member(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let found = json::member(parent, key);
    guard found else { fail(str(scope, key, " is missing")); }
    return found;
}

fn only_keys(object: json::Node&, scope: const u8[:], allowed: const u8[:][]) {
    json::each(object) { child =>
        var known = false;
        for name in allowed { known = known || name == child.key; }
        if !known { fail(str(scope, child.key, " is not a tuning key")); }
    };
}

fn object(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let node .= member(parent, scope, key);
    match node.val {
        Obj o => node,
        _ => fail(str(scope, key, " must be an object")),
    }
}

fn integer(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> i64 {
    let value, ok = json::as_i64(member(parent, scope, key));
    guard ok else { fail(str(scope, key, " must be an integer")); }
    return value;
}

fn number(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value, ok = json::as_f64(member(parent, scope, key));
    guard ok else { fail(str(scope, key, " must be a number")); }
    return value as f32;
}

fn positive(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value > 0.0 else { fail(str(scope, key, " must be greater than 0, got ", value)); }
    return value;
}

fn non_negative(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value >= 0.0 else { fail(str(scope, key, " must not be negative, got ", value)); }
    return value;
}

fn fraction(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value >= 0.0 && value < 1.0 else {
        fail(str(scope, key, " must be from 0 up to but not including 1, got ", value));
    }
    return value;
}

fn vector(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    let node .= member(parent, scope, key);
    var parts: f32[3] = [0.0, 0.0, 0.0];
    var count = 0;
    match node.val {
        Arr a => {
            json::each(node) { child =>
                let value, ok = json::as_f64(child);
                guard ok else { fail(str(scope, key, " must hold numbers")); }
                if count < 3 { parts[count] = value as f32; }
                count++;
            };
        },
        _ => fail(str(scope, key, " must be an array of 3 numbers")),
    }
    guard count == 3 else { fail(str(scope, key, " must have 3 numbers, got ", count)); }
    return float3 { parts[0], parts[1], parts[2] };
}

fn positive_vector(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    let v = vector(parent, scope, key);
    guard v.x > 0.0 && v.y > 0.0 && v.z > 0.0 else {
        fail(str(scope, key, " must be greater than 0 on every axis"));
    }
    return v;
}
