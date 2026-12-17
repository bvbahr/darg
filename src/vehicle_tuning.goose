// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The driving values skelly keeps only in code, one constant for every car, which a drivable body needs
// (content/vehicle_tuning.json). They are darg's until skelly carries them as content; each cites the
// skelly commit, file and symbol it stands in for, so it can be retired the day skelly moves it. The
// commit must be the one the vehicle sources pin, so moving the pin has every stand-in checked again.

namespace vehicle_tuning;

import content;
import exception;
import json;
import math;

struct VehicleTuning {
    steering_lock:      f32, // rad, the centre-line wheel's turn at full lock
    spring_hz:          f32, // each corner's natural frequency on its spring
    damping_ratio:      f32, // of each corner's spring
    parked_length:      f32, // m, the spring's length with the vehicle parked
    drag_coefficient:   f32,
    air_density:        f32, // kg/m3
    rolling_resistance: f32, // of the load
    min_load_share:     f32, // the least share of the weight the lever rule leaves a wheel
    // The share a gear must pull over the one held for skelly's bench to shift to it: the margin a manual
    // box (which has none of its own) takes when the automatic rule runs on it.
    bench_shift_margin: f32,
}

let PATH = "content/vehicle_tuning.json";

let KEYS = ["steering_lock", "spring_hz", "damping_ratio", "parked_length", "drag_coefficient", "air_density",
            "rolling_resistance", "min_load_share", "bench_shift_margin"];

// Reads and validates the file at `path`, whose citations must name `skelly_commit`. The error is empty
// on success.
fn read(path: const u8[:], skelly_commit: const u8[:]) -> VehicleTuning, u8[] {
    fn parse_pinned(root: json::Node&) -> VehicleTuning { return parse(root, skelly_commit); }
    return content::read<VehicleTuning>("vehicle tuning", path, parse_pinned);
}

// Validates `text` as a vehicle tuning document whose citations name `skelly_commit`. The error is empty
// on success.
fn load(text: u8[:], skelly_commit: const u8[:]) -> VehicleTuning, u8[] {
    fn parse_pinned(root: json::Node&) -> VehicleTuning { return parse(root, skelly_commit); }
    return content::load<VehicleTuning>("vehicle tuning", text, parse_pinned);
}

fn parse(root: json::Node&, commit: const u8[:]) -> VehicleTuning {
    content::only_keys(root, "", KEYS);
    return VehicleTuning {
        steering_lock: content::between(cited(root, "steering_lock", commit), "steering_lock.", "value", 0.0,
                                        PI / 2.0),
        spring_hz:        content::positive(cited(root, "spring_hz", commit), "spring_hz.", "value"),
        damping_ratio:    content::positive(cited(root, "damping_ratio", commit), "damping_ratio.", "value"),
        parked_length:    content::positive(cited(root, "parked_length", commit), "parked_length.", "value"),
        drag_coefficient: content::non_negative(cited(root, "drag_coefficient", commit), "drag_coefficient.", "value"),
        air_density:      content::non_negative(cited(root, "air_density", commit), "air_density.", "value"),
        rolling_resistance: content::non_negative(cited(root, "rolling_resistance", commit), "rolling_resistance.",
                                                  "value"),
        min_load_share:     content::fraction(cited(root, "min_load_share", commit), "min_load_share.", "value"),
        bench_shift_margin: content::non_negative(cited(root, "bench_shift_margin", commit), "bench_shift_margin.", "value"),
    };
}

// The entry `key`: its value, and the skelly commit, file and symbol it stands in for.
fn cited(root: json::Node&, key: const u8[:], commit: const u8[:]) -> json::Node& {
    let entry .= content::object(root, "", key);
    let scope = str(key, ".");
    content::only_keys(entry, scope, ["value", "skelly"]);
    let skelly .= content::object(entry, scope, "skelly");
    let citation = str(scope, "skelly.");
    content::only_keys(skelly, citation, ["commit", "file", "symbol"]);
    guard string(skelly, citation, "commit") == commit else {
        exception::throw(str(citation, "commit must be the skelly commit the vehicle sources pin, ", commit));
    }
    guard is_path(string(skelly, citation, "file")) else {
        exception::throw(str(citation, "file must be a path within skelly's repository, its parts letters, ",
                             "digits, '.', '_' and '-', none of them '.' or '..'"));
    }
    guard is_symbol(string(skelly, citation, "symbol")) else {
        exception::throw(str(citation, "symbol must be a name, or names joined by '.', as TypeScript writes them"));
    }
    return entry;
}

fn string(parent: json::Node&, scope: const u8[:], key: const u8[:]) -> const u8[:] {
    let value, ok = json::as_string(content::member(parent, scope, key));
    guard ok else { exception::throw(str(scope, key, " must be a string")); }
    return value;
}

// A relative path of one or more parts joined by '/'.
fn is_path(path: const u8[:]) -> bool {
    var start = 0;
    for i in path.len + 1 {
        if i == path.len || path[i] == '/' {
            let part = path[start..i];
            if part.len == 0 || part == "." || part == ".." { return false; }
            start = i + 1;
        } else if !(is_alnum(path[i]) || path[i] == '.' || path[i] == '_' || path[i] == '-') {
            return false;
        }
    }
    return true;
}

// One or more identifiers joined by '.'.
fn is_symbol(symbol: const u8[:]) -> bool {
    var start = 0;
    for i in symbol.len + 1 {
        if i == symbol.len || symbol[i] == '.' {
            if i == start { return false; }
            start = i + 1;
        } else if !(is_alnum(symbol[i]) || symbol[i] == '_' || symbol[i] == '$') || (i == start && is_digit(symbol[i])) {
            return false;
        }
    }
    return true;
}

fn is_alnum(c: u8) -> bool { is_digit(c) || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') }

fn is_digit(c: u8) -> bool { c >= '0' && c <= '9' }
