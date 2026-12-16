// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Diagnostic boxes the box car carries in the tests and the 4x4 does not: one above each wheel, placed where a
// tyre reaches at full bump, so a wheel that collided with its chassis would show at once. They are the
// tests', not the car's spec, which S4's 4x4 adopts without them.

namespace probes;

import car;
import carspec;
import content;
import exception;
import json;
import physics;
import vec;

let PATH = "src/tests/fixtures/fender_probes.json";

// Half extents of a box, its distance from the centreline, and its height above the ground.
struct Fenders { half: float3, x: f32, height: f32 }

fn read() -> Fenders {
    let f, err = content::read<Fenders>("fender probes", PATH, parse);
    guard err.len == 0 else { abort(err); }
    return f;
}

fn parse(root: json::Node&) -> Fenders {
    content::only_keys(root, "", ["source", "half", "x", "height"]);
    let text, ok = json::as_string(content::member(root, "", "source"));
    guard ok && text.len > 0 else { exception::throw("source must be a text that says where the numbers come from"); }
    return Fenders {
        half:   content::positive_vector(root, "", "half"),
        x:      content::positive(root, "", "x"),
        height: content::positive(root, "", "height"),
    };
}

// The box above each wheel's anchor on `chassis`, with the chassis' own friction and no mass.
fn attach(chassis: physics::Body, spec: carspec::Spec, fenders: Fenders) {
    let def = physics::ShapeDef {
        material:         physics::SurfaceMaterial { friction: spec.chassis.friction, .. },
        update_body_mass: false,
        ..
    };
    let sides: f32[2] = [1.0, -1.0];
    for z in [spec.front.z, spec.rear.z] {
        for side in sides {
            let at = physics::Transform { p: float3 { side * fenders.x, fenders.height, z }, q: physics::quat_identity };
            physics::create_box_shape(chassis, def, fenders.half, at);
        }
    }
}
