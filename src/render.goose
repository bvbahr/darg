// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Draws a list of convex shapes, each a mesh at a rigid transform in one colour, lit by one light
// under a sky. A mesh is built once from a physics hull, the same geometry a body collides with, so
// a box and any other hull draw the same way. What to draw and from where is the caller's.

namespace render;

import gfx;
import look;
import mat;
import physics;
import vec;

// One corner of one flat-shaded triangle.
struct Vertex { pos: float3, normal: float3 }

// Triangles in a vertex buffer, three corners each, wound counterclockwise seen from outside.
struct Mesh { vertices: gfx::Buffer, count: i64 }

struct Item {
    mesh:      Mesh,
    transform: physics::Transform,
    color:     float3,
    gridded:   bool,  // drawn with the renderer's grid lines on it
}

struct Renderer { pipeline: gfx::Pipeline, light: look::Light, grid: look::Grid }

// The vertex shader's block: std140 lays out two mat4s with no padding.
struct Placement { model: float4x4, view_projection: float4x4 }

// The fragment shader's block; a grid spacing of 0 draws no grid.
struct Surface { color: float4, light: float4, sky: float4, grid: float4 }

let VERTEX_SHADER = embed_shader("vert", """
    layout(location = 0) in vec3 a_pos;
    layout(location = 1) in vec3 a_normal;
    layout(set = 1, binding = 0) uniform Placement {
        mat4 model;
        mat4 view_projection;
    };
    layout(location = 0) out vec3 v_world;
    layout(location = 1) out vec3 v_normal;
    void main() {
        vec4 world = model * vec4(a_pos, 1.0);
        v_world = world.xyz;
        v_normal = mat3(model) * a_normal;
        gl_Position = view_projection * world;
    }
    """);

// Lambert light plus an ambient share tinted by the sky. Grid lines are a pixel wide at any distance,
// fading out where they would crowd closer than a pixel apart.
let FRAGMENT_SHADER = embed_shader("frag", """
    layout(location = 0) in vec3 v_world;
    layout(location = 1) in vec3 v_normal;
    layout(set = 3, binding = 0) uniform Surface {
        vec4 color;   // rgb
        vec4 light;   // xyz toward the light, w the ambient share
        vec4 sky;     // rgb, w how far the ambient light leans from white to it
        vec4 grid;    // rgb the line colour, w the spacing in metres
    };
    layout(location = 0) out vec4 result;
    void main() {
        vec3 base = color.rgb;
        if (grid.w > 0.0) {
            vec2 cell = v_world.xz / grid.w;
            vec2 width = fwidth(cell);
            vec2 distance = abs(fract(cell - 0.5) - 0.5) / width;
            float line = 1.0 - min(min(distance.x, distance.y), 1.0);
            float crowding = clamp(max(width.x, width.y) * 2.0 - 1.0, 0.0, 1.0);
            base = mix(base, grid.rgb, line * (1.0 - crowding));
        }
        vec3 n = normalize(v_normal);
        float direct = max(dot(n, light.xyz), 0.0);
        vec3 ambient = light.w * mix(vec3(1.0), sky.rgb, sky.w);
        result = vec4(base * (ambient + (1.0 - light.w) * direct), 1.0);
    }
    """);

fn create(light: look::Light, grid: look::Grid) -> Renderer {
    let desc = gfx::PipelineDesc { cull: gfx::CULL_BACK, depth_test: true, depth_write: true };
    return Renderer { pipeline: gfx::pipeline(VERTEX_SHADER, FRAGMENT_SHADER, desc), light: light,
                      grid: grid };
}

fn release(r: Renderer) {
    gfx::release(r.pipeline);
}

// The hull's faces, flat shaded. A convex hull holds its own centre, so a face whose normal points
// towards the centre is wound the wrong way and is turned round.
fn hull_mesh(hull: physics::Hull) -> Mesh {
    let corners = physics::vertices(hull);
    var centre = float3_0;
    for c in corners { centre += c; }
    centre /= corners.len as f32;

    var vertices: Vertex[>..] = [];
    for t in physics::triangles(hull) {
        let a = corners[t.x];
        var b = corners[t.y];
        var c = corners[t.z];
        var normal = normalize(cross(b - a, c - a));
        if dot(normal, a - centre) < 0.0 {
            let swap = b;
            b = c;
            c = swap;
            normal = -normal;
        }
        vertices.append([Vertex { pos: a, normal: normal }, Vertex { pos: b, normal: normal },
                         Vertex { pos: c, normal: normal }]);
    }
    return Mesh { vertices: gfx::vertex_buffer(bytes_of(vertices)), count: vertices.len };
}

fn box_mesh(half_extents: float3) -> Mesh {
    let hull = physics::create_box_hull(half_extents);
    defer physics::destroy(hull);
    return hull_mesh(hull);
}

fn release(m: Mesh) {
    gfx::release(m.vertices);
}

// Draws `items` to the screen, over the sky, as seen through `view_projection`.
fn draw(r: Renderer&, items: const Item[:], view_projection: float4x4) {
    let sky = r.light.sky;
    gfx::begin_screen(float4 { sky.x, sky.y, sky.z, 1.0 });
    gfx::bind(r.pipeline);
    for item in items {
        gfx::uniforms(gfx::VERTEX, 0, Placement { model: model_matrix(item.transform),
                                                   view_projection: view_projection });
        gfx::uniforms(gfx::FRAGMENT, 0, surface(r, item));
        gfx::bind_vertex_buffer(item.mesh.vertices);
        gfx::draw(item.mesh.count);
    }
    gfx::end_pass();
}

fn surface(r: Renderer&, item: Item) -> Surface {
    let toward = r.light.toward;
    let sky = r.light.sky;
    let grid = r.grid.color;
    return Surface {
        color: float4 { item.color.x, item.color.y, item.color.z, 1.0 },
        light: float4 { toward.x, toward.y, toward.z, r.light.ambient },
        sky:   float4 { sky.x, sky.y, sky.z, r.light.sky_tint },
        grid:  float4 { grid.x, grid.y, grid.z, if item.gridded { r.grid.spacing } else { 0.0 } },
    };
}

// A rigid transform as a model matrix: the rotation's columns, then the translation.
fn model_matrix(t: physics::Transform) -> float4x4 {
    let r = physics::rotation_matrix(t.q);
    return [float4 { r.cx.x, r.cx.y, r.cx.z, 0.0 }, float4 { r.cy.x, r.cy.y, r.cy.z, 0.0 },
            float4 { r.cz.x, r.cz.y, r.cz.z, 0.0 }, float4 { t.p.x, t.p.y, t.p.z, 1.0 }];
}
