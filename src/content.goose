// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Designer-facing JSON documents (content/), and the checks every value in them goes through. A
// document is refused whole, naming the offending key: there is no default to fall back on, so a
// mistake is an error at load and never a quietly different game. Each document's own module says
// which keys it has (tuning.goose, look.goose).

namespace content;

import exception;
import json;
import math;
import os;
import std;

// Reads the document at `path` and parses it with `Parse`. The error is empty on success.
fn read<T, Parse>(name: const u8[:], path: const u8[:]) -> T, u8[] {
    var text: u8[>..] = [];
    guard read_file(path, text) else { return default<T>(), str(name, ": cannot read ", path); }
    return load<T>(name, text, Parse);
}

// Parses `text` as JSON and hands its root to `Parse`, whose checks throw on the first bad value.
// The error names the document and is empty on success.
fn load<T, Parse>(name: const u8[:], text: u8[:]) -> T, u8[] {
    var doc:     json::Node[>..] = [];
    var decoded: u8[>..]         = [];
    let root, err = json::parse(text, doc, decoded);
    guard root else { return default<T>(), str(name, ": ", err); }
    var parsed = default<T>();
    fn parse_root() { parsed = Parse(root); }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(parse_root) { message => refusal = str(name, ": ", message); };
    guard refusal.len == 0 else { return default<T>(), refusal; }
    return parsed, "";
}

// --- the checks every value goes through ---------------------------------------------------------
// `scope` is the dotted path of the object holding `key`, so a message names the key in full.

fn member(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let found = json::member(parent, key);
    guard found else { exception::throw(str(scope, key, " is missing")); }
    return found;
}

// Each key of `object` is one of `allowed`, given once: a lookup finds only the first of two, so the
// other would be ignored however wrong it was.
fn only_keys(object: json::Node&, scope: const u8[:], allowed: const u8[:][]) {
    json::each(object) { child =>
        var known = false;
        for name in allowed { known = known || name == child.key; }
        if !known { exception::throw(str(scope, child.key, " is not a known key")); }
        var given = 0;
        json::each(object) { other =>
            if other.key == child.key { given++; }
        };
        if given > 1 { exception::throw(str(scope, child.key, " is given ", given, " times")); }
    };
}

fn object(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> json::Node& {
    let node .= member(parent, scope, key);
    match node.val {
        Obj o => node,
        _ => exception::throw(str(scope, key, " must be an object")),
    }
}

fn integer(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> i64 {
    let value, ok = json::as_i64(member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be an integer")); }
    return value;
}

fn number(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value, ok = json::as_f64(member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be a number")); }
    return narrowed(value, scope, key);
}

// A JSON number as the f32 everything downstream works in. One beyond f32's range would become an
// infinity, which passes a check such as "greater than 0" and then poisons the physics or the camera.
fn narrowed(value: f64, scope: const u8[:], key: const u8[:]) -> f32 {
    let narrow = value as f32;
    guard is_finite(narrow) else { exception::throw(str(scope, key, " is out of range, got ", value)); }
    return narrow;
}

fn positive(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value > 0.0 else { exception::throw(str(scope, key, " must be greater than 0, got ", value)); }
    return value;
}

fn non_negative(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value >= 0.0 else { exception::throw(str(scope, key, " must not be negative, got ", value)); }
    return value;
}

fn fraction(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value >= 0.0 && value < 1.0 else {
        exception::throw(str(scope, key, " must be from 0 up to but not including 1, got ", value));
    }
    return value;
}

// A share of something: from 0 to 1, both included.
fn share(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> f32 {
    let value = number(parent, scope, key);
    guard value >= 0.0 && value <= 1.0 else {
        exception::throw(str(scope, key, " must be from 0 to 1, got ", value));
    }
    return value;
}

// A number strictly between `low` and `high`.
fn between(parent: json::Node&, scope: const u8[:], key: const u8[:], low: f32, high: f32) -> f32 {
    let value = number(parent, scope, key);
    guard value > low && value < high else {
        exception::throw(str(scope, key, " must be between ", low, " and ", high, ", got ", value));
    }
    return value;
}

// A number from `low` to `high`, both included.
fn within(parent: json::Node&, scope: const u8[:], key: const u8[:], low: f32, high: f32) -> f32 {
    let value = number(parent, scope, key);
    guard value >= low && value <= high else {
        exception::throw(str(scope, key, " must be from ", low, " to ", high, ", got ", value));
    }
    return value;
}

// A whole number from `low` to `high`, both included.
fn integer_within(parent: json::Node&, scope: const u8[:], key: const u8[:], low: i64, high: i64) -> i64 {
    let value = integer(parent, scope, key);
    guard value >= low && value <= high else {
        exception::throw(str(scope, key, " must be from ", low, " to ", high, ", got ", value));
    }
    return value;
}

// A string of `min_bytes` to `max_bytes`, as a view of the document's text.
fn text(parent: json::Node&, scope: const u8[:], key: const u8[:], min_bytes: i64, max_bytes: i64) -> const u8[:] {
    let value, ok = json::as_string(member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be a string")); }
    guard value.len >= min_bytes && value.len <= max_bytes else {
        exception::throw(str(scope, key, " must be ", min_bytes, " to ", max_bytes, " bytes long, got ", value.len));
    }
    return value;
}

// An array of `min_count` to `max_count` elements, for the caller to walk with `json::each`.
fn array(parent: json::Node&, scope: const u8[:], key: const u8[:], min_count: i64, max_count: i64) -> json::Node& {
    let node .= member(parent, scope, key);
    match node.val {
        Arr a => {
            guard a.count >= min_count && a.count <= max_count else {
                exception::throw(str(scope, key, " must have ", min_count, " to ", max_count, " elements, got ",
                                     a.count));
            }
        },
        _ => exception::throw(str(scope, key, " must be an array")),
    }
    return node;
}

// The element `node` of an array as an object; `name` is its full path.
fn object_at(node: json::Node&, name: const u8[:]) -> json::Node& {
    match node.val {
        Obj o => node,
        _ => exception::throw(str(name, " must be an object")),
    }
}

fn vector(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    var parts: f32[3] = [0.0; 3];
    numbers(member(parent, scope, key), scope, key, parts);
    return float3 { parts[0], parts[1], parts[2] };
}

// The element `node` of an array as a 3-vector; `name` is its full path.
fn vector_at(node: json::Node&, name: const u8[:]) -> float3 {
    var parts: f32[3] = [0.0; 3];
    numbers(node, name, "", parts);
    return float3 { parts[0], parts[1], parts[2] };
}

// The element `node` of an array as a 2-vector; `name` is its full path.
fn pair_at(node: json::Node&, name: const u8[:]) -> float2 {
    var parts: f32[2] = [0.0; 2];
    numbers(node, name, "", parts);
    return float2 { parts[0], parts[1] };
}

// Fills `parts` from an array of exactly as many numbers, named `scope` then `key` in a refusal.
fn numbers(node: json::Node&, scope: const u8[:], key: const u8[:], parts: f32[:]) {
    let n = parts.len;
    var count = 0;
    match node.val {
        Arr a => {
            json::each(node) { child =>
                let value, ok = json::as_f64(child);
                guard ok else { exception::throw(str(scope, key, " must hold numbers")); }
                if count < n { parts[count] = narrowed(value, scope, key); }
                count++;
            };
        },
        _ => exception::throw(str(scope, key, " must be an array of ", n, " numbers")),
    }
    guard count == n else { exception::throw(str(scope, key, " must have ", n, " numbers, got ", count)); }
}

fn positive_vector(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    let v = vector(parent, scope, key);
    guard v.x > 0.0 && v.y > 0.0 && v.z > 0.0 else {
        exception::throw(str(scope, key, " must be greater than 0 on every axis"));
    }
    return v;
}

// A direction: any vector but zero, returned at unit length.
fn direction(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    let v = vector(parent, scope, key);
    guard length(v) > 0.0 else { exception::throw(str(scope, key, " must not be zero")); }
    return normalize(v);
}

// An RGB colour, each channel from 0 to 1.
fn color(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    let c = vector(parent, scope, key);
    guard c.x >= 0.0 && c.x <= 1.0 && c.y >= 0.0 && c.y <= 1.0 && c.z >= 0.0 && c.z <= 1.0 else {
        exception::throw(str(scope, key, " must have every channel from 0 to 1"));
    }
    return c;
}
