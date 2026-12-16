// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the showroom shows (content/showroom.json): which vehicle, the orbit it is looked over from, and
// the ground it stands on, checked as content.goose checks every document. The light and the grid are
// the look's; the ground's colour is the stage's own, as a course's are its materials'.

namespace stage;

import content;
import exception;
import json;
import orbit;

type Name = u8[..64];

struct Stage {
    vehicle:             Name,   // a blueprint of skelly's registry
    orbit:               orbit::Tuning,
    ground_half_extents: float3, // the ground is a slab with its top at y = 0
    ground_color:        float3, // as it shows on screen (sRGB)
}

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Stage, u8[] {
    return content::read<Stage>("showroom", path, parse);
}

// Validates `text` as a showroom document. The error is empty on success.
fn load(text: u8[:]) -> Stage, u8[] {
    return content::load<Stage>("showroom", text, parse);
}

fn parse(root: json::Node&) -> Stage {
    content::only_keys(root, "", ["vehicle", "orbit", "ground"]);
    let ground .= content::object(root, "", "ground");
    content::only_keys(ground, "ground.", ["half_extents", "color"]);
    var s = Stage { vehicle: "", orbit: orbit::parse_tuning(content::object(root, "", "orbit"), "orbit."),
                    ground_half_extents: content::positive_vector(ground, "ground.", "half_extents"),
                    ground_color: content::color(ground, "ground.", "color") };
    let vehicle, ok = json::as_string(content::member(root, "", "vehicle"));
    guard ok && vehicle.len > 0 && vehicle.len <= 64 else {
        exception::throw("vehicle must name a blueprint in 1 to 64 characters");
    }
    s.vehicle.append(vehicle);
    return s;
}
