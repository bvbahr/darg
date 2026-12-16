// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The driving values skelly keeps only in code, one constant for every car, which a drivable body needs
// (content/vehicle_tuning.json). They are darg's until skelly carries them as content; each names the
// skelly file and symbol it stands in for, so it can be retired the day skelly moves it.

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
}

let KEYS = ["steering_lock", "spring_hz", "damping_ratio", "parked_length", "drag_coefficient", "air_density",
            "rolling_resistance"];

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> VehicleTuning, u8[] {
    return content::read<VehicleTuning>("vehicle tuning", path, parse);
}

// Validates `text` as a vehicle tuning document. The error is empty on success.
fn load(text: u8[:]) -> VehicleTuning, u8[] {
    return content::load<VehicleTuning>("vehicle tuning", text, parse);
}

fn parse(root: json::Node&) -> VehicleTuning {
    content::only_keys(root, "", KEYS);
    return VehicleTuning {
        steering_lock:      content::between(cited(root, "steering_lock"), "steering_lock.", "value", 0.0, PI / 2.0),
        spring_hz:          content::positive(cited(root, "spring_hz"), "spring_hz.", "value"),
        damping_ratio:      content::positive(cited(root, "damping_ratio"), "damping_ratio.", "value"),
        parked_length:      content::positive(cited(root, "parked_length"), "parked_length.", "value"),
        drag_coefficient:   content::non_negative(cited(root, "drag_coefficient"), "drag_coefficient.", "value"),
        air_density:        content::non_negative(cited(root, "air_density"), "air_density.", "value"),
        rolling_resistance: content::non_negative(cited(root, "rolling_resistance"), "rolling_resistance.", "value"),
    };
}

// The entry `key`: its value, and the skelly file and symbol it stands in for.
fn cited(root: json::Node&, key: const u8[:]) -> json::Node& {
    let entry .= content::object(root, "", key);
    let scope = str(key, ".");
    content::only_keys(entry, scope, ["value", "skelly"]);
    let source, ok = json::as_string(content::member(entry, scope, "skelly"));
    guard ok && source.len > 0 else {
        exception::throw(str(scope, "skelly must name the file and symbol the value stands in for"));
    }
    return entry;
}
