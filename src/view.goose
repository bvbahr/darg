// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the player sees of the simulation: the course, its bodies and props and the 4x4, drawn through the
// follow camera behind the 4x4 or through the free camera. It reads the simulation and never changes it. Moving
// bodies are drawn at their pose between the last two steps (pose.goose), so motion is smooth at any
// frame rate. The course's static elements are drawn from their bodies' hulls and its paved regions
// from the triangles their meshes collide with, merged into one mesh a material, and its markers into
// one mesh a colour.

namespace view;

import assembly;
import camera;
import course;
import free_camera;
import gfx;
import glb;
import look;
import mesh;
import paving;
import physics;
import pose;
import render;
import rig;
import sim;
import vehicle_draw;

root struct View {
    look:     look::Look          = default<look::Look>(),
    renderer: render::Renderer    = default<render::Renderer>(),
    follow:   camera::Camera      = default<camera::Camera>(),
    free:     free_camera::Camera = default<free_camera::Camera>(),
    library:  render::Mesh        = default<render::Mesh>(),          // the vehicle's; its parts' meshes are parts of it
    // The vehicle's parts, then each of the course's targets, then each of its props, then the static meshes.
    items:        render::Item[>..]       = [],
    parts:        vehicle_draw::Part[>..] = [],
    first_target: i64                     = 0,
}

// Where prop `i` of `s`'s course is among `v`'s items: after the vehicle's parts and the targets.
fn prop_item(v: View&, s: sim::Sim&, i: i64) -> i64 {
    return v.first_target + s.course.targets.len + i;
}

// Sets `v` up to show `s`, whose vehicle is assembled in `a` from `meshes`.
fn create(v: View&, l: look::Look, s: sim::Sim&, a: assembly::Assembly&, meshes: glb::Meshes&) {
    v.look = l;
    v.renderer = render::create(l.light, l.grid);
    v.follow = camera::create(l.camera, s.chassis_pose.current);
    v.free = free_camera::create(l.free_camera, s.course);
    let c = s.course;
    v.library = vehicle_draw::add(v.items, v.parts, meshes, a, s.car.rig);
    v.first_target = v.items.len;
    for i in c.targets.len {
        v.items.push(moving(sim::target_body(s, i), c.materials[c.targets[i].material].color));
    }
    for i in c.props.len {
        v.items.push(moving(sim::prop_body(s, i), c.materials[c.props[i].material].color));
    }
    var p = paving::Paving { .. };
    let paved = paving::pave(c, p);
    // sim::create built the same regions from the same course.
    guard paved.len == 0 else { abort(str("a built course failed to pave: ", paved)); }
    for m in c.materials.len {
        var vertices: mesh::Vertex[>..] = [];
        for i in c.elements.len {
            if c.elements[i].material == m && p.region_of[i] == paving::NONE {
                mesh::append_body(vertices, sim::element_body(s, i));
            }
        }
        mesh::append_paving(vertices, p, m);
        if vertices.len > 0 {
            v.items.push(still(render::upload(vertices), c.materials[m].color, true));
        }
    }
    for i in c.markers.len {
        let color = c.markers[i].color;
        var first = true;
        for k in i { first = first && c.markers[k].color != color; }
        guard first else { continue; }
        var vertices: mesh::Vertex[>..] = [];
        for marker in c.markers[i..] {
            if marker.color == color {
                let hull = physics::create_hull(course::points(c, marker.shape));
                mesh::append_hull(vertices, hull, marker.transform);
                physics::destroy(hull);
            }
        }
        v.items.push(still(render::upload(vertices), color, false));
    }
}

// The item of a moving body's hull, in the body's own frame, which `draw` places each frame.
fn moving(body: physics::Body, color: float3) -> render::Item {
    var vertices: mesh::Vertex[>..] = [];
    let hull = physics::hull(physics::shapes(body)[0]);
    mesh::append_hull(vertices, hull, physics::transform_identity);
    physics::destroy(hull);
    return still(render::upload(vertices), color, false);
}

// An opaque item where its mesh's own frame puts it, in a colour picked as it shows on screen; the
// moving ones are placed again each frame.
fn still(m: render::Mesh, color: float3, gridded: bool) -> render::Item {
    return render::Item { mesh: m, model: render::model_matrix(physics::transform_identity),
                          color: render::opaque(color), see_through: false, gridded: gridded };
}

// The vehicle's parts share the library's buffer, released once with it.
fn release(v: View&) {
    for item in v.items[v.first_target..v.items.len] { render::release(item.mesh); }
    render::release(v.library);
    render::release(v.renderer);
}

// Draws one frame `alpha` of the way from the simulation's last step to its current one, over the
// frame's `seconds`: through the free camera moved by `cmd` when `inspecting`, else through the
// follow camera turned and zoomed by `chase`. The follow camera keeps easing behind the vehicle either
// way, so switching back finds it in place.
fn draw(v: View&, s: sim::Sim&, alpha: f32, seconds: f32, inspecting: bool, cmd: free_camera::Command,
        chase: camera::Command) {
    let chassis = pose::between(s.chassis_pose, alpha);
    var wheels = [chassis; rig::CORNERS];
    for i in rig::CORNERS { wheels[i] = pose::between(s.wheel_poses[i], alpha); }
    vehicle_draw::place(v.items, v.parts, chassis, wheels);
    // The targets as drawn this frame, which the free camera rides with.
    var targets: physics::Transform[>..] = [];
    for i in s.course.targets.len {
        targets.push(sim::target_pose(s, i, alpha));
        v.items[v.first_target + i].model = render::model_matrix(targets[i]);
    }
    for i in s.course.props.len {
        v.items[prop_item(v, s, i)].model = render::model_matrix(sim::prop_pose(s, i, alpha));
    }
    camera::steer(v.follow, chase);
    camera::follow(v.follow, chassis, seconds);
    if inspecting {
        free_camera::advance(v.free, cmd, seconds, v.look.free_camera, s.course, targets);
        render::draw(v.renderer, v.items, free_camera::view_projection(v.free, v.look.free_camera, aspect()),
                     v.free.position);
    } else {
        render::draw(v.renderer, v.items, follow_view_projection(v), v.follow.eye);
    }
}

// World to clip space through the follow camera, for the screen as it is.
fn follow_view_projection(v: View&) -> float4x4 {
    return camera::view_projection(v.follow, aspect());
}

fn aspect() -> f32 {
    let size = gfx::screen_size();
    return size.x as f32 / size.y;
}
