// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The renderer's checks that need a GPU device, run headless by `mise run render-smoke`: that each
// entry point's view draws its subject over the background, that see-through surfaces blend in linear
// light, the farther under the nearer, and that the grid shows far off as its cells' mean colour rather
// than moire. Each prints ok or FAIL; any FAIL stops it with an error. Beyond those, how the pictures
// look is judged by eye.
//
// The packages are pinned here as in darg.goose and tests.goose, and `mise run pins` checks that they agree.

import gfx from "github.com/aardappel/goose_gfx@73c712244c647d399330fbb774eab91db96da8af";
import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import assembly;
import course;
import course_load;
import exception;
import free_camera;
import glb;
import look;
import mat;
import mesh;
import orbit;
import render;
import showroom_view;
import sim;
import sources;
import stage;
import tuning;
import vec;
import vehicle;
import view;

let WIDTH = 640;
let HEIGHT = 360;
let TUNING = "content/tuning.json";
let LOOK = "content/look.json";
let COURSE = "content/course/course.json";
let STAGE = "content/showroom.json";

// The least share of the screen each view's subject must change from the background alone: half of what
// it covers from where its camera starts, the game's box 0.014 and the showroom's vehicle 0.12.
let BOX_SHARE = 0.007;
let VEHICLE_SHARE = 0.06;

// Two panes of half opacity over black, the red nearer: blended in linear light, the farther first, the
// middle pixel is red 0.5 and blue 0.25, which encode to sRGB 188 and 137. Blended in sRGB it would be
// 128 and 64; the nearer drawn first would swap red and blue.
let PANE_OPACITY: f32  = 0.5;
let BLENDED:      int3 = int3 { 188, 0, 137 };
let BLEND_TOLERANCE = 2;
let FIELD_OF_VIEW: f32 = 45.0;

// Gridded ground seen from high above, whose cells come out between under one and about six pixels
// across from the top of the screen to its bottom: the distances where a grid drawn unfiltered beats into
// moire. Black lines w of a cell wide cover 2w - w^2 of it, so the ground's mean is its colour times 1
// less that. A square of BEAT_BLOCK pixels spans several cells, so a filtered grid gives each square
// about that mean, and moire shows as squares that stray from it: by over a quarter of it with lines
// sampled a pixel wide, against a fifth of a percent filtered.
let GRID_GROUND:      f32    = 0.5;
let GRID_LINE_WIDTH:  f32    = 0.05;
let GRID_GROUND_HALF: f32    = 2000.0;
let GRID_EYE:         float3 = float3 { 0.0, 60.0, 0.0 };
let GRID_AIM:         float3 = float3 { 40.0, 0.0, 104.0 };
let GRID_FAR:         f32    = 5000.0;
let BEAT_BLOCK = 16;
let MEAN_TOLERANCE = 0.01;    // of the cells' mean
let BEAT_TOLERANCE = 0.01;    // of the cells' mean, as the squares' standard deviation

fn main() {
    guard gfx::open_headless(WIDTH, HEIGHT) else { abort(str("gfx: ", gfx::error())); }
    defer gfx::close();
    let failures = game_draws_its_box() + showroom_draws_its_vehicle() + see_through_panes_blend_in_linear_light()
                 + far_grid_shows_its_cells_mean();
    guard failures == 0 else { abort(str("render-check: ", failures, " failed")); }
}

fn game_draws_its_box() -> i64 {
    let t, tuning_err = tuning::read(TUNING);
    guard tuning_err.len == 0 else { abort(tuning_err); }
    let l, look_err = look::read(LOOK);
    guard look_err.len == 0 else { abort(look_err); }
    var c = course::Course { .. };
    let course_err = course_load::read(COURSE, c);
    guard course_err.len == 0 else { abort(course_err); }
    var world = sim::create(t, c);
    defer sim::destroy(world);
    var scene = view::create(l, world);
    defer view::release(scene);

    gfx::frame();
    view::draw(scene, world, 1.0, 0.0, false, free_camera::IDLE);
    let drawn = gfx::read_pixels(gfx::screen());
    // The same frame without the box, which is the view's first item.
    gfx::frame();
    render::draw(scene.renderer, scene.items[1..scene.items.len], view::follow_view_projection(scene),
                 scene.follow.eye);
    let background = gfx::read_pixels(gfx::screen());
    return over_background("the game draws its box", drawn, background, BOX_SHARE);
}

fn showroom_draws_its_vehicle() -> i64 {
    let st, stage_err = stage::read(STAGE);
    guard stage_err.len == 0 else { abort(stage_err); }
    let l, look_err = look::read(LOOK);
    guard look_err.len == 0 else { abort(look_err); }
    var s = sources::Sources { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var v = vehicle::Vehicle { .. };
    fn load() {
        sources::locate(s);
        vehicle::load(v, a, meshes, s, st.vehicle);
    }
    var refusal: u8[>..] = [];
    exception::try<u8[]>(load) { message => refusal.append(message); };
    guard refusal.len == 0 else { abort(refusal); }

    var sr = showroom_view::Showroom { .. };
    showroom_view::create(sr, l, st, a, meshes, v);
    defer showroom_view::release(sr);
    orbit::aim(sr.orbit, st.orbit.yaw_degrees, st.orbit.pitch_degrees);

    gfx::frame();
    showroom_view::draw(sr);
    let drawn = gfx::read_pixels(gfx::screen());
    gfx::frame();
    render::draw(sr.renderer, sr.items[0..1], showroom_view::view_projection(sr), orbit::eye(sr.orbit));
    let background = gfx::read_pixels(gfx::screen());
    return over_background("the showroom draws its vehicle", drawn, background, VEHICLE_SHARE);
}

// Whether the view's frame differs from the ground and sky alone, seen the same way, over enough of the
// screen.
fn over_background(name: const u8[:], drawn: const u8[:], background: const u8[:], least: f64) -> i64 {
    var changed = 0;
    var p = 0;
    while p < drawn.len {
        if drawn[p..p + 3] != background[p..p + 3] { changed++; }
        p += 4;
    }
    let share = changed as f64 / (drawn.len / 4);
    guard share >= least else {
        print(str("FAIL render-check: ", name, ": it changes ", share, " of the screen from the background, ",
                  "under the ", least, " its subject must"));
        return 1;
    }
    print(str("ok   render-check: ", name, ", changing ", share, " of the screen from the background"));
    return 0;
}

// Two panes facing the eye, one behind the other, under one placement, so only their geometry tells
// which is nearer; the nearer is listed first.
fn see_through_panes_blend_in_linear_light() -> i64 {
    // Under a black sky with all light ambient and untinted, a surface shows its colour as it is.
    let light = look::Light { toward: float3 { 0.0, 0.0, 1.0 }, ambient: 1.0, sky: float3_0, sky_tint: 0.0 };
    var r = render::create(light, look::Grid { color: float3_0, spacing: 1.0, line_width: 0.02 });
    defer render::release(r);
    var corners: mesh::Vertex[>..] = [];
    pane(corners, 1.0);
    pane(corners, -1.0);
    let both = render::upload(corners);
    defer render::release(both);
    let near = render::Item { mesh: render::part(both, corners, 0, 6), model: render::moved(float3_0),
                              color: float4 { 1.0, 0.0, 0.0, PANE_OPACITY }, see_through: true, gridded: false };
    let far = render::Item { mesh: render::part(both, corners, 6, 6), model: render::moved(float3_0),
                             color: float4 { 0.0, 0.0, 1.0, PANE_OPACITY }, see_through: true, gridded: false };
    let items: render::Item[2] = [near, far];
    let eye = float3 { 0.0, 0.0, 5.0 };
    let projection = perspective(radians(FIELD_OF_VIEW), WIDTH as f32 / HEIGHT, 0.1, 100.0);

    gfx::frame();
    render::draw(r, items, mul(projection, look_at(eye, float3_0, float3 { 0.0, 1.0, 0.0 })), eye);
    let px = gfx::read_pixels(gfx::screen());
    let size = gfx::screen_size();
    let at = ((size.y / 2) * size.x + size.x / 2) * 4;
    let seen = int3 { px[at], px[at + 1], px[at + 2] };
    let off = seen - BLENDED;
    guard max(abs(off.x), max(abs(off.y), abs(off.z))) <= BLEND_TOLERANCE else {
        print(str("FAIL render-check: overlapping see-through panes show ", seen, " where they overlap, not ",
                  BLENDED));
        return 1;
    }
    print(str("ok   render-check: overlapping see-through panes blend in linear light, the farther first"));
    return 0;
}

// Ground filling the screen, far beyond its top, gridded in black under all-ambient light, as the panes.
fn far_grid_shows_its_cells_mean() -> i64 {
    let light = look::Light { toward: float3 { 0.0, 1.0, 0.0 }, ambient: 1.0, sky: float3_0, sky_tint: 0.0 };
    var r = render::create(light, look::Grid { color: float3_0, spacing: 1.0, line_width: GRID_LINE_WIDTH });
    defer render::release(r);
    let h = GRID_GROUND_HALF;
    var corners: mesh::Vertex[>..] = [];
    for p in [float3 { -h, 0.0, -h }, float3 { -h, 0.0, h }, float3 { h, 0.0, h },
              float3 { -h, 0.0, -h }, float3 { h, 0.0, h }, float3 { h, 0.0, -h }] {
        corners.push(mesh::Vertex { pos: p, normal: float3 { 0.0, 1.0, 0.0 } });
    }
    let ground = render::upload(corners);
    defer render::release(ground);
    let items: render::Item[1] = [render::Item { mesh: ground, model: render::moved(float3_0),
                                                 color: float4 { GRID_GROUND, GRID_GROUND, GRID_GROUND, 1.0 },
                                                 see_through: false, gridded: true }];
    let projection = perspective(radians(FIELD_OF_VIEW), WIDTH as f32 / HEIGHT, 1.0, GRID_FAR);

    gfx::frame();
    render::draw(r, items, mul(projection, look_at(GRID_EYE, GRID_AIM, float3 { 0.0, 1.0, 0.0 })), GRID_EYE);
    let means = square_means(gfx::read_pixels(gfx::screen()), gfx::screen_size());
    let w = GRID_LINE_WIDTH as f64;
    let expected = GRID_GROUND * (1.0 - (2.0 * w - w * w));
    var mean = 0.0;
    for m in means { mean += m; }
    mean /= means.len;
    var spread = 0.0;
    for m in means { spread += (m - mean) * (m - mean); }
    spread = sqrt(spread / means.len);
    let off = abs(mean - expected) / expected;
    let beat = spread / expected;
    guard off <= MEAN_TOLERANCE && beat <= BEAT_TOLERANCE else {
        print(str("FAIL render-check: far gridded ground averages ", mean, " against its cells' ", expected,
                  " (off by ", off, "), its squares straying by ", beat, " of it"));
        return 1;
    }
    print(str("ok   render-check: far gridded ground averages its cells' mean, off by ", off,
              ", its squares straying by ", beat, " of it"));
    return 0;
}

// The mean linear green of each whole square of BEAT_BLOCK pixels of the RGBA8 frame `px`.
fn square_means(px: const u8[:], size: int2) -> f64[] {
    var means: f64[>..] = [];
    for row in size.y / BEAT_BLOCK {
        for column in size.x / BEAT_BLOCK {
            var sum = 0.0;
            for y in BEAT_BLOCK {
                for x in BEAT_BLOCK {
                    let at = ((row * BEAT_BLOCK + y) * size.x + column * BEAT_BLOCK + x) * 4;
                    sum += render::decoded(px[at + 1] / 255.0);
                }
            }
            means.push(sum / (BEAT_BLOCK * BEAT_BLOCK));
        }
    }
    return means;
}

// A two metre square at depth `z`, facing +z.
fn pane(corners: mesh::Vertex[>..]&, z: f32) {
    let normal = float3 { 0.0, 0.0, 1.0 };
    for p in [float3 { -1.0, -1.0, z }, float3 { 1.0, -1.0, z }, float3 { 1.0, 1.0, z },
              float3 { -1.0, -1.0, z }, float3 { 1.0, 1.0, z }, float3 { -1.0, 1.0, z }] {
        corners.push(mesh::Vertex { pos: p, normal: normal });
    }
}
