// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the showroom shows: an assembled vehicle standing on the ground, every part drawn from its model
// where the assembly placed it, looked over through the orbit camera.

namespace showroom_view;

import assembly;
import frame;
import gfx;
import glb;
import look;
import math;
import mesh;
import orbit;
import render;
import stage;
import vec;
import vehicle;

root struct Showroom {
    renderer: render::Renderer  = default<render::Renderer>(),
    orbit:    orbit::Orbit      = default<orbit::Orbit>(),
    library:  render::Mesh      = default<render::Mesh>(),  // every model's corners; the parts' meshes are parts of it
    ground:   render::Mesh      = default<render::Mesh>(),
    items:    render::Item[>..] = [],                       // the ground first, then the vehicle's parts
}

// Sets `sr` up to show the vehicle assembled in `a` from `meshes`, standing as `v` says.
fn create(sr: Showroom&, l: look::Look, st: stage::Stage, a: assembly::Assembly&, meshes: glb::Meshes&,
          v: vehicle::Vehicle&) {
    sr.renderer = render::create(l.light, l.grid);
    var corners: mesh::Vertex[>..] = [];
    for c in meshes.corners { corners.push(mesh::Vertex { pos: c.pos, normal: c.normal }); }
    sr.library = render::upload(corners);
    sr.ground = render::box_mesh(st.ground_half_extents);
    sr.items.push(render::Item { mesh: sr.ground, model: render::moved(-frame::UP * st.ground_half_extents.y),
                                 color: render::opaque(st.ground_color), see_through: false, gridded: true });

    // Each spring is sized so that its hub sits at its site under its share of the weight, so the pose the
    // vehicle settles to on its springs is the assembled one, level, at the standing height (W1.1).
    let lift = frame::UP * vehicle::standing_height(v);
    for f in a.fittings {
        let model = a.models[f.model];
        // A mirrored fitting draws the model's reflected twin, which still faces its normals.
        add(sr, meshes, corners, if f.mirror { model.twin } else { model.mesh }, render::moved(f.at + lift));
    }
    for kit in a.stowed {
        add(sr, meshes, corners, a.models[kit.model].mesh, render::placed(kit.rotation, kit.translation + lift));
    }
    sr.orbit = orbit::create(st.orbit, middle(a) + lift);
}

fn release(sr: Showroom&) {
    render::release(sr.ground);
    render::release(sr.library);
    render::release(sr.renderer);
}

fn draw(sr: Showroom&) {
    let eye = orbit::eye(sr.orbit);
    // From under the ground's plane the ground would hide the vehicle, so it is left out.
    let first = if dot(eye, frame::UP) > 0.0 { 0 } else { 1 };
    render::draw(sr.renderer, sr.items[first..sr.items.len], view_projection(sr), eye);
}

// World to clip space through the orbit, for the screen as it is.
fn view_projection(sr: Showroom&) -> float4x4 {
    let size = gfx::screen_size();
    return orbit::view_projection(sr.orbit, size.x as f32 / size.y);
}

// Each primitive of `model`, placed by `placement`, in its material's colour. `corners` are the library's.
fn add(sr: Showroom&, meshes: glb::Meshes&, corners: const mesh::Vertex[:], model: glb::Model, placement: float4x4) {
    for i in model.count {
        let p = meshes.primitives[model.first + i];
        sr.items.push(render::Item { mesh: render::part(sr.library, corners, p.first, p.count), model: placement,
                                     color: p.material.color, see_through: p.material.blend, gridded: false });
    }
}

// The middle of the vehicle's boxes, which the orbit turns about.
fn middle(a: assembly::Assembly&) -> float3 {
    var low = float3 { INF, INF, INF };
    var high = float3 { -INF, -INF, -INF };
    for b in a.boxes {
        low = float3 { min(low.x, b.min.x), min(low.y, b.min.y), min(low.z, b.min.z) };
        high = float3 { max(high.x, b.max.x), max(high.y, b.max.y), max(high.z, b.max.z) };
    }
    return (low + high) / 2.0;
}
