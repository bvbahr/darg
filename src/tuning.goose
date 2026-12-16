// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The designer-facing numbers of the simulation (content/tuning.json), checked as content.goose
// checks every document.

namespace tuning;

import content;
import exception;
import json;

struct Ground { half_extents: float3, friction: f32 }

struct Box { half_extents: float3, density: f32, friction: f32, spawn: float3, push_force: f32 }

struct Input { stick_deadzone: f32 }

struct Tuning { step_hz: i64, gravity: float3, ground: Ground, box: Box, input: Input }

// The fastest fixed step the simulation accepts: past it a frame could not hold a single step.
let MAX_STEP_HZ = 1000;

// Reads and validates the file at `path`. The error is empty on success.
fn read(path: const u8[:]) -> Tuning, u8[] {
    return content::read<Tuning>("tuning", path, parse);
}

// Validates `text` as a tuning document. The error is empty on success.
fn load(text: u8[:]) -> Tuning, u8[] {
    return content::load<Tuning>("tuning", text, parse);
}

fn parse(root: json::Node&) -> Tuning {
    content::only_keys(root, "", ["step_hz", "gravity", "ground", "box", "input"]);
    let step_hz = content::integer(root, "", "step_hz");
    if step_hz < 1 || step_hz > MAX_STEP_HZ {
        exception::throw(str("step_hz must be from 1 to ", MAX_STEP_HZ, ", got ", step_hz));
    }
    let ground .= content::object(root, "", "ground");
    content::only_keys(ground, "ground.", ["half_extents", "friction"]);
    let box .= content::object(root, "", "box");
    content::only_keys(box, "box.", ["half_extents", "density", "friction", "spawn", "push_force"]);
    let input .= content::object(root, "", "input");
    content::only_keys(input, "input.", ["stick_deadzone"]);
    return Tuning {
        step_hz: step_hz,
        gravity: content::vector(root, "", "gravity"),
        ground: Ground {
            half_extents: content::positive_vector(ground, "ground.", "half_extents"),
            friction:     content::non_negative(ground, "ground.", "friction"),
        },
        box: Box {
            half_extents: content::positive_vector(box, "box.", "half_extents"),
            density:      content::positive(box, "box.", "density"),
            friction:     content::non_negative(box, "box.", "friction"),
            spawn:        content::vector(box, "box.", "spawn"),
            push_force:   content::non_negative(box, "box.", "push_force"),
        },
        input: Input { stick_deadzone: content::fraction(input, "input.", "stick_deadzone") },
    };
}
