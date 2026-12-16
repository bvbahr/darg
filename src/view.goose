// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the player sees of the simulation: the course and its bodies drawn through the follow camera.
// It reads the simulation and never changes it. Moving bodies are drawn at their pose between the
// last two steps (pose.goose), so motion is smooth at any frame rate. The course's static elements
// are drawn from their bodies' hulls, merged into one mesh a material, and its markers into one mesh
// a colour.

namespace view;

import camera;
import course;
import gfx;
import look;
import mesh;
import physics;
import pose;
import render;
import sim;

struct View {
    look:     look::Look,
    renderer: render::Renderer,
    camera:   camera::Camera,
    // The stand-in box, then each of the course's targets, then the static meshes.
    items: render::Item[>..],
}

// Where the targets' items start: the box is the first.
let FIRST_TARGET = 1;

fn create(l: look::Look, s: sim::Sim&) -> View {
    var v = View {
        look:     l,
        renderer: render::create(l.light, l.grid),
        camera:   camera::create(l.camera, s.box_pose.current),
        items:    [],
    };
    let c = s.course;
    v.items.push(render::Item { mesh: render::box_mesh(s.tuning.box.half_extents), transform: s.box_pose.current,
                                color: l.box_color, gridded: false });
    for i in c.targets.len {
        var vertices: mesh::Vertex[>..] = [];
        let hull = physics::hull(physics::shapes(sim::target_body(s, i))[0]);
        mesh::append_hull(vertices, hull, physics::transform_identity);
        physics::destroy(hull);
        v.items.push(render::Item { mesh: render::upload(vertices), transform: sim::target_pose(s, i, 1.0),
                                    color: c.materials[c.targets[i].material].color, gridded: false });
    }
    for m in c.materials.len {
        var vertices: mesh::Vertex[>..] = [];
        for i in c.elements.len {
            if c.elements[i].material == m { mesh::append_body(vertices, sim::element_body(s, i)); }
        }
        if vertices.len > 0 {
            v.items.push(render::Item { mesh: render::upload(vertices), transform: physics::transform_identity,
                                        color: c.materials[m].color, gridded: true });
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
        v.items.push(render::Item { mesh: render::upload(vertices), transform: physics::transform_identity,
                                    color: color, gridded: false });
    }
    return v;
}

fn release(v: View&) {
    for item in v.items { render::release(item.mesh); }
    render::release(v.renderer);
}

// Draws one frame `alpha` of the way from the simulation's last step to its current one, with the
// camera eased over the frame's `seconds`.
fn draw(v: View&, s: sim::Sim&, alpha: f32, seconds: f32) {
    let box = pose::between(s.box_pose, alpha);
    v.items[0].transform = box;
    for i in s.course.targets.len { v.items[FIRST_TARGET + i].transform = sim::target_pose(s, i, alpha); }
    camera::follow(v.camera, box, seconds);
    let size = gfx::screen_size();
    render::draw(v.renderer, v.items, camera::view_projection(v.camera, size.x as f32 / size.y));
}
