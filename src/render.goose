// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Draws a list of meshes, each placed by a model matrix in one colour, lit by one light under a sky. A
// mesh is a physics hull, the same geometry a body collides with, or a model's triangles as read from
// its file. What to draw and from where is the caller's.
//
// Light is added up and see-through surfaces blended in linear colour, as glTF's base colours are given,
// into a half-float target; one last pass encodes it to sRGB on the screen. The screen is gfx's RGBA8
// texture, which no copy can fill from an sRGB texture, so an sRGB target would be decoded and encoded
// again on the way; the half-float one keeps the blend's precision until the one encode. The look's
// colours are picked as they show on screen, so they are sRGB and decoded (`linear`) before they are lit.

namespace render;

import gfx;
import look;
import mat;
import math;
import physics;
import std;
import vec;

// One corner of one flat-shaded triangle.
struct Vertex { pos: float3, normal: float3 }

// Triangles in a vertex buffer, three corners each, wound counterclockwise seen from outside: the
// corners `first` to `first + count`, whose mean is `centre`. A part of a mesh (`part`) shares its
// buffer, which is released with the whole.
struct Mesh { vertices: gfx::Buffer, first: i64, count: i64, centre: float3 }

struct Item {
    mesh:        Mesh,
    model:       float4x4,
    color:       float4,  // linear RGB, and the opacity in w
    see_through: bool,    // blended over what lies behind it by its opacity, rather than covering it
    gridded:     bool,    // drawn with the renderer's grid lines on it
}

struct Renderer {
    opaque:      gfx::Pipeline,
    see_through: gfx::Pipeline,
    encode:      gfx::Pipeline,
    nearest:     gfx::Sampler,
    scene:       gfx::Texture,  // the frame in linear colour, at the screen's size
    depth:       gfx::Texture,
    size:        int2,          // the targets' size; 0 until the first frame makes them
    light:       look::Light,
    grid:        look::Grid,
}

// The scene target's format: linear colour, blended at half-float precision.
let SCENE_FORMAT = gfx::RGBA16F;

// The vertex shader's block: std140 lays out two mat4s with no padding.
struct Placement { model: float4x4, view_projection: float4x4 }

// The fragment shader's block; a grid spacing of 0 draws no grid.
struct Surface { color: float4, light: float4, sky: float4, grid: float4 }

// A see-through item and how far it lies from the eye.
struct Far { item: i64, distance: f32 }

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

// Lambert light plus an ambient share tinted by the sky, in linear colour. Grid lines are a pixel wide at
// any distance, fading out where they would crowd closer than a pixel apart.
let FRAGMENT_SHADER = embed_shader("frag", """
    layout(location = 0) in vec3 v_world;
    layout(location = 1) in vec3 v_normal;
    layout(set = 3, binding = 0) uniform Surface {
        vec4 color;   // linear rgb, a the opacity
        vec4 light;   // xyz toward the light, w the ambient share
        vec4 sky;     // linear rgb, w how far the ambient light leans from white to it
        vec4 grid;    // linear rgb the line colour, w the spacing in metres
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
        result = vec4(base * (ambient + (1.0 - light.w) * direct), color.a);
    }
    """);

// One triangle over the whole target, `v_uv` (0, 0) at its top left.
let FULL_SCREEN_SHADER = embed_shader("vert", """
    layout(location = 0) out vec2 v_uv;
    void main() {
        vec2 p = vec2(float((gl_VertexIndex << 1) & 2), float(gl_VertexIndex & 2));
        v_uv = p;
        gl_Position = vec4(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0);
    }
    """);

// The linear frame, encoded to sRGB texel for texel.
let ENCODE_SHADER = embed_shader("frag", """
    layout(location = 0) in vec2 v_uv;
    layout(set = 2, binding = 0) uniform sampler2D scene;
    layout(location = 0) out vec4 result;
    void main() {
        vec3 c = clamp(texture(scene, v_uv).rgb, 0.0, 1.0);
        result = vec4(mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)), 1.0);
    }
    """);

fn create(light: look::Light, grid: look::Grid) -> Renderer {
    guard gfx::format_supported(SCENE_FORMAT, gfx::COLOR_TARGET | gfx::SAMPLED) else {
        abort("gfx: this device cannot draw into a half-float target, which the renderer blends in");
    }
    let opaque = gfx::PipelineDesc { cull: gfx::CULL_BACK, depth_test: true, depth_write: true };
    // A see-through surface hides nothing behind it, so it leaves the depth for what is drawn after it.
    let see_through = gfx::PipelineDesc { cull: gfx::CULL_BACK, depth_test: true, depth_write: false,
                                          blend: gfx::BLEND_ALPHA };
    return Renderer { opaque: gfx::pipeline(VERTEX_SHADER, FRAGMENT_SHADER, opaque),
                      see_through: gfx::pipeline(VERTEX_SHADER, FRAGMENT_SHADER, see_through),
                      encode:      gfx::pipeline(FULL_SCREEN_SHADER, ENCODE_SHADER),
                      nearest:     gfx::sampler(gfx::NEAREST, gfx::CLAMP), scene: gfx::Texture { 0 },
                      depth: gfx::Texture { 0 }, size: int2 { 0, 0 }, light: light, grid: grid };
}

fn release(r: Renderer) {
    release_targets(r);
    gfx::release(r.nearest);
    gfx::release(r.encode);
    gfx::release(r.see_through);
    gfx::release(r.opaque);
}

// Makes the targets at the screen's size, when it is not theirs.
fn fit(r: Renderer&) {
    let size = gfx::screen_size();
    guard size != r.size else { return; }
    release_targets(r);
    r.scene = gfx::render_target(size.x, size.y, SCENE_FORMAT);
    r.depth = gfx::texture2d(size.x, size.y, gfx::DEPTH, gfx::DEPTH_TARGET);
    r.size = size;
}

fn release_targets(r: Renderer) {
    guard r.size.x > 0 else { return; }
    gfx::release(r.depth);
    gfx::release(r.scene);
}

// An sRGB colour, as the look's colours are picked, in linear light.
fn linear(srgb: float3) -> float3 {
    return float3 { decoded(srgb.x), decoded(srgb.y), decoded(srgb.z) };
}

// A look colour as an opaque surface's.
fn opaque(srgb: float3) -> float4 {
    let c = linear(srgb);
    return float4 { c.x, c.y, c.z, 1.0 };
}

fn decoded(c: f32) -> f32 {
    let exponent: f32 = 2.4;
    return if c <= 0.04045 { c / 12.92 } else { pow((c + 0.055) / 1.055, exponent) };
}

// The corners as a mesh of their own.
fn mesh(vertices: const Vertex[:]) -> Mesh {
    return Mesh { vertices: gfx::vertex_buffer(bytes_of(vertices)), first: 0, count: vertices.len,
                  centre: mean(vertices) };
}

// The corners `first` to `first + count` of `whole`, whose corners are `vertices`.
fn part(whole: Mesh, vertices: const Vertex[:], first: i64, count: i64) -> Mesh {
    return Mesh { vertices: whole.vertices, first: whole.first + first, count: count,
                  centre: mean(vertices[first..first + count]) };
}

fn mean(vertices: const Vertex[:]) -> float3 {
    var sum = float3_0;
    for v in vertices { sum += v.pos; }
    return if vertices.len > 0 { sum / vertices.len as f32 } else { float3_0 };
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
    return mesh(vertices);
}

fn box_mesh(half_extents: float3) -> Mesh {
    let hull = physics::create_box_hull(half_extents);
    defer physics::destroy(hull);
    return hull_mesh(hull);
}

// Releases a mesh made whole, never a part of one.
fn release(m: Mesh) {
    gfx::release(m.vertices);
}

// Draws `items` to the screen, over the sky, as seen from `eye` through `view_projection`: the opaque
// ones first, then the see-through ones over them, the farthest first so the nearer blend over it. How far
// one lies is how far its mesh's centre is once placed, not its placement's origin, which a model's
// primitives all share.
fn draw(r: Renderer&, items: const Item[:], view_projection: float4x4, eye: float3) {
    fit(r);
    let sky = linear(r.light.sky);
    guard gfx::begin_pass(r.scene, r.depth, float4 { sky.x, sky.y, sky.z, 1.0 }) else {
        abort(str("gfx: ", gfx::error()));
    }
    gfx::bind(r.opaque);
    for item in items {
        if !item.see_through { draw_item(r, item, view_projection); }
    }

    var behind: Far[>..] = [];
    for i in items.len {
        if items[i].see_through { behind.push(Far { item: i, distance: length(placed_centre(items[i]) - eye) }); }
    }
    sort(behind) { a, b => a.distance > b.distance };
    gfx::bind(r.see_through);
    for far in behind { draw_item(r, items[far.item], view_projection); }
    gfx::end_pass();

    guard gfx::begin_pass(gfx::screen(), gfx::Texture { 0 }, float4 { 0.0, 0.0, 0.0, 1.0 }) else {
        abort(str("gfx: ", gfx::error()));
    }
    gfx::bind(r.encode);
    gfx::bind_texture(gfx::FRAGMENT, 0, r.scene, r.nearest);
    gfx::draw(3, 1, 0, 0);
    gfx::end_pass();
}

// Where an item's mesh's centre lies once the item is placed.
fn placed_centre(item: Item) -> float3 {
    let c = item.mesh.centre;
    return xyz(item.model[0] * c.x + item.model[1] * c.y + item.model[2] * c.z + item.model[3]);
}

fn draw_item(r: Renderer&, item: Item, view_projection: float4x4) {
    gfx::uniforms(gfx::VERTEX, 0, Placement { model: item.model, view_projection: view_projection });
    gfx::uniforms(gfx::FRAGMENT, 0, surface(r, item));
    gfx::bind_vertex_buffer(item.mesh.vertices);
    gfx::draw(item.mesh.count, 1, item.mesh.first, 0);
}

fn surface(r: Renderer&, item: Item) -> Surface {
    let toward = r.light.toward;
    let sky = linear(r.light.sky);
    let grid = linear(r.grid.color);
    return Surface {
        color: item.color,
        light: float4 { toward.x, toward.y, toward.z, r.light.ambient },
        sky:   float4 { sky.x, sky.y, sky.z, r.light.sky_tint },
        grid:  float4 { grid.x, grid.y, grid.z, if item.gridded { r.grid.spacing } else { 0.0 } },
    };
}

// A rigid transform as a model matrix: the rotation's columns, then the translation.
fn model_matrix(t: physics::Transform) -> float4x4 {
    let r = physics::rotation_matrix(t.q);
    return placed([r.cx, r.cy, r.cz], t.p);
}

// A model matrix that turns by the matrix `columns`, then moves by `move`.
fn placed(columns: float3[3], move: float3) -> float4x4 {
    return [float4 { columns[0].x, columns[0].y, columns[0].z, 0.0 },
            float4 { columns[1].x, columns[1].y, columns[1].z, 0.0 },
            float4 { columns[2].x, columns[2].y, columns[2].z, 0.0 }, float4 { move.x, move.y, move.z, 1.0 }];
}

// A model matrix that only moves, by `move`.
fn moved(move: float3) -> float4x4 {
    return placed([float3 { 1.0, 0.0, 0.0 }, float3 { 0.0, 1.0, 0.0 }, float3 { 0.0, 0.0, 1.0 }], move);
}
