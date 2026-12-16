// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the player sees of the simulation: its bodies drawn through the follow camera. It reads the
// simulation and never changes it. Moving bodies are drawn at their pose between the last two steps
// (pose.goose), so motion is smooth at any frame rate.

namespace view;

import camera;
import gfx;
import look;
import physics;
import pose;
import render;
import sim;

struct View {
    look:     look::Look,
    renderer: render::Renderer,
    camera:   camera::Camera,
    ground:   render::Mesh,
    box:      render::Mesh,
}

fn create(l: look::Look, s: sim::Sim&) -> View {
    let t = s.tuning;
    return View {
        look:     l,
        renderer: render::create(l.light, l.ground_grid),
        camera:   camera::create(l.camera, s.box_pose.current),
        ground:   render::box_mesh(t.ground.half_extents),
        box:      render::box_mesh(t.box.half_extents),
    };
}

fn release(v: View) {
    render::release(v.box);
    render::release(v.ground);
    render::release(v.renderer);
}

// Draws one frame `alpha` of the way from the simulation's last step to its current one, with the
// camera eased over the frame's `seconds`.
fn draw(v: View&, s: sim::Sim&, alpha: f32, seconds: f32) {
    let items = frame(v, s, alpha, seconds);
    render::draw(v.renderer, items, view_projection(v), v.camera.eye);
}

// What `draw` draws, the ground first and then the box, with the camera eased as it says.
fn frame(v: View&, s: sim::Sim&, alpha: f32, seconds: f32) -> render::Item[2] {
    let box = pose::between(s.box_pose, alpha);
    camera::follow(v.camera, box, seconds);
    return [
        render::Item { mesh: v.ground, model: render::model_matrix(physics::transform(s.ground)),
                       color: render::opaque(v.look.ground_color), see_through: false, gridded: true },
        render::Item { mesh: v.box, model: render::model_matrix(box), color: render::opaque(v.look.box_color),
                       see_through: false, gridded: false },
    ];
}

// World to clip space through the camera, for the screen as it is.
fn view_projection(v: View&) -> float4x4 {
    let size = gfx::screen_size();
    return camera::view_projection(v.camera, size.x as f32 / size.y);
}
