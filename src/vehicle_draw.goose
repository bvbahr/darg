// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A driven vehicle's models, each moved with the body that carries it: a road wheel's with its wheel,
// everything else (the spare and the kit stowed on it included) with the chassis. The parts are placed
// in their body's frame once, from where the assembly put them, and each frame only the bodies move.

namespace vehicle_draw;

import assembly;
import glb;
import mat;
import mesh;
import physics;
import render;
import rig;
import std;
import vec;

// The body a part moves with: the chassis, or a road wheel by its corner.
let CHASSIS = -1;

// One drawn primitive: its item among the view's, the body it moves with, and where it sits in that
// body's frame.
struct Part { item: i64, body: i64, local: float4x4 }

// Appends the vehicle `a` assembles from `meshes`, driven as rig `r`, to `items`, and what moves each to
// `parts`. Returns the mesh of every model's corners, uploaded once, which the parts' meshes are parts
// of: the caller releases it.
fn add(items: render::Item[>..]&, parts: Part[>..]&, meshes: glb::Meshes&, a: assembly::Assembly&, r: rig::Rig)
       -> render::Mesh {
    var corners: mesh::Vertex[>..] = [];
    for c in meshes.corners { corners.push(mesh::Vertex { pos: c.pos, normal: c.normal }); }
    let library = render::upload(corners);
    for f, i in a.fittings {
        let model = a.models[f.model];
        // A mirrored fitting draws the model's reflected twin, which still faces its normals.
        let drawn = if f.mirror { model.twin } else { model.mesh };
        let body = body_of(r, i);
        let origin = if body == CHASSIS { float3_0 } else { r.corners[body].site };
        add_model(items, parts, library, corners, meshes, drawn, body, render::moved(f.at - origin));
    }
    for kit in a.stowed {
        add_model(items, parts, library, corners, meshes, a.models[kit.model].mesh, CHASSIS,
                  render::placed(kit.rotation, kit.translation));
    }
    return library;
}

// The corner whose wheel fitting `i` is, or CHASSIS.
fn body_of(r: rig::Rig, i: i64) -> i64 {
    for c, k in r.corners {
        if c.fitting == i { return k; }
    }
    return CHASSIS;
}

// Each primitive of `model`, moving with `body` at `local` in its frame. `corners` are `library`'s.
fn add_model(items: render::Item[>..]&, parts: Part[>..]&, library: render::Mesh, corners: const mesh::Vertex[:],
             meshes: glb::Meshes&, model: glb::Model, body: i64, local: float4x4) {
    for i in model.count {
        let p = meshes.primitives[model.first + i];
        parts.push(Part { item: items.len, body: body, local: local });
        items.push(render::Item { mesh: render::part(library, corners, p.first, p.count), model: local,
                                  color: p.material.color, see_through: p.material.blend, gridded: false });
    }
}

// Moves every part with its body: the chassis at `chassis`, each corner's wheel at `wheels`.
fn place(items: render::Item[>..]&, parts: const Part[:], chassis: physics::Transform,
         wheels: const physics::Transform[:]) {
    let at_chassis = render::model_matrix(chassis);
    var at_wheels = [at_chassis; rig::CORNERS];
    for i in rig::CORNERS { at_wheels[i] = render::model_matrix(wheels[i]); }
    for p in parts {
        let carrier = if p.body == CHASSIS { at_chassis } else { at_wheels[p.body] };
        items[p.item].model = mul(carrier, p.local);
    }
}
