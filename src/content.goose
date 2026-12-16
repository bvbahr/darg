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

// The document `base` with the partial document `over` laid over it: each value `over` gives replaces
// the one at the same place in `base`, an object's members one by one and anything else whole, and the
// rest of `base` stays. `over` may only name what `base` has, so a misspelt key is refused rather than
// left to do nothing; what it gives is checked when the result is parsed as `base` would be. The error
// names `name` and is empty on success.
fn overridden(name: const u8[:], base: u8[:], over: u8[:]) -> u8[], u8[] {
    var base_doc:     json::Node[>..] = [];
    var base_decoded: u8[>..]         = [];
    let base_root, base_err = json::parse(base, base_doc, base_decoded);
    guard base_root else { return "", str(name, ": ", base_err); }
    var over_doc:     json::Node[>..] = [];
    var over_decoded: u8[>..]         = [];
    let over_root, over_err = json::parse(over, over_doc, over_decoded);
    guard over_root else { return "", str(name, " override: ", over_err); }
    guard is_object(base_root) && is_object(over_root) else { return "", str(name, " override: must be an object"); }
    var out:     u8[>..] = [];
    var scope:   u8[>..] = [];
    var refusal: u8[>..] = [];
    guard keys_once(over_root, scope, refusal) && laid(out, base_root, over_root, scope, refusal) else {
        return "", str(name, " override: ", refusal);
    }
    return out, "";
}

// Whether every object in `node`, itself and all it holds, gives each key once; false, saying where in
// `refusal`, if not. A lookup finds only the first of two, so the merge would drop the other unseen.
// `path` names `node`, a key after a dot and an array's element by its index, as "vehicle.probe[0]"; it is
// grown and given back as the document is walked.
recursive fn keys_once(node: json::Node&, path: u8[>..]&, refusal: u8[>..]&) -> bool {
    let object = is_object(node);
    var i = 0;
    var c = node.first;
    while c {
        let outer = path.len;
        if object {
            if outer > 0 { path.push('.'); }
            path.append(c.key);
            var given = 0;
            var other = node.first;
            while other {
                if other.key == c.key { given++; }
                other .= other.next;
            }
            if given > 1 {
                refusal.append(str(path, " is given ", given, " times"));
                return false;
            }
        } else {
            path.append(str("[", i, "]"));
        }
        guard keys_once(c, path, refusal) else { return false; }
        path.resize(outer);
        i++;
        c .= c.next;
    }
    return true;
}

// The object `base` with the object `over` laid over it, written to `out`; false, saying why in `refusal`,
// where `over` names what `base` has not. `scope` is the dotted path to `base`, grown and given back as
// the objects are walked.
recursive fn laid(out: u8[>..]&, base: json::Node&, over: json::Node&, scope: u8[>..]&, refusal: u8[>..]&) -> bool {
    var c = over.first;
    while c {
        guard json::member(base, c.key) else {
            refusal.append(str(scope, c.key, " is not a known key"));
            return false;
        }
        c .= c.next;
    }
    out.push('{');
    var kept = base.first;
    var first = true;
    while kept {
        if !first { out.push(','); }
        first = false;
        json::format_key(out, kept.key);
        let replaced = json::member(over, kept.key);
        if !replaced {
            json::format_node(out, kept);
        } else if !is_object(kept) {
            json::format_node(out, replaced);
        } else if is_object(replaced) {
            let outer = scope.len;
            scope.append(kept.key);
            scope.push('.');
            guard laid(out, kept, replaced, scope, refusal) else { return false; }
            scope.resize(outer);
        } else {
            refusal.append(str(scope, kept.key, " must be an object"));
            return false;
        }
        kept .= kept.next;
    }
    out.push('}');
    return true;
}

fn is_object(node: json::Node&) -> bool {
    match node.val {
        Obj o => true,
        _ => false,
    }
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

fn vector(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> float3 {
    var parts: f32[3] = [0.0; 3];
    numbers(member(parent, scope, key), scope, key, parts);
    return float3 { parts[0], parts[1], parts[2] };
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
