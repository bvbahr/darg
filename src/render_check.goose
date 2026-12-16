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
import camera;
import command;
import course;
import course_load;
import exception;
import free_camera;
import glb;
import look;
import mass;
import mat;
import mesh;
import orbit;
import render;
import rig;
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
// it covers from where its camera starts, the game's 4x4 0.074 and the showroom's vehicle 0.12.
let CAR_SHARE = 0.037;
let VEHICLE_SHARE = 0.06;

// A prop thrown up at this speed for this many steps has left its authored place.
let THROWN_SPEED: f32 = 5.0;
let THROWN_STEPS = 6;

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

// The points a pixel's footprint is counted at, and how far, in the full linear range, a pixel may stray
// from the lines' share counted so: an 8-bit sRGB step is about 0.006 at the ground's brightness, so
// rounding to it is off by half that, and the count is off by under 1 / FLAT_SAMPLES.
let FLAT_SAMPLES = 4096;
let FLAT_TOLERANCE = 0.006;

// The ground seen from above, its top left corner off the lines in both axes; the wall faces -z in a grid
// plane, z on a whole metre.
let ABOVE_RIGHT:  float3 = float3 { 1.0, 0.0, 0.0 };
let ABOVE_DOWN:   float3 = float3 { 0.0, 0.0, 1.0 };
let ABOVE_CORNER: float3 = float3 { 0.37, 0.0, 0.61 };
let WALL_RIGHT:   float3 = float3 { -1.0, 0.0, 0.0 };
let WALL_DOWN:    float3 = float3 { 0.0, -1.0, 0.0 };
let WALL_CORNER:  float3 = float3 { 5.29, 2.0, 3.0 };

fn main() {
    guard gfx::open_headless(WIDTH, HEIGHT) else { abort(str("gfx: ", gfx::error())); }
    defer gfx::close();
    let failures = game_draws_its_4x4_and_props() + showroom_draws_its_vehicle() + see_through_panes_blend_in_linear_light()
                 + far_grid_shows_its_cells_mean()
                 + flat_grid_matches("near lines are drawn sharp at their width", ABOVE_RIGHT, ABOVE_DOWN,
                                     ABOVE_CORNER, 0.02, 0.1)
                 + flat_grid_matches("lines under a pixel wide are drawn a pixel wide and fainter", ABOVE_RIGHT,
                                     ABOVE_DOWN, ABOVE_CORNER, 0.3, 0.05)
                 + flat_grid_matches("lines filling most of a cell take their neighbours' share", ABOVE_RIGHT,
                                     ABOVE_DOWN, ABOVE_CORNER, 0.45, 0.6)
                 + flat_grid_matches("lines easing to their mean take their neighbours' share", ABOVE_RIGHT,
                                     ABOVE_DOWN, ABOVE_CORNER, 0.7, 0.05)
                 + flat_grid_matches("a wall in a grid plane takes only the lines across it", WALL_RIGHT,
                                     WALL_DOWN, WALL_CORNER, 0.02, 0.1);
    guard failures == 0 else { abort(str("render-check: ", failures, " failed")); }
}

// The game as it starts, checked for its 4x4 and then for a prop thrown up.
fn game_draws_its_4x4_and_props() -> i64 {
    let t, tuning_err = tuning::read(TUNING);
    guard tuning_err.len == 0 else { abort(tuning_err); }
    let l, look_err = look::read(LOOK);
    guard look_err.len == 0 else { abort(look_err); }
    var c = course::Course { .. };
    let course_err = course_load::read(COURSE, c);
    guard course_err.len == 0 else { abort(course_err); }
    let start = course::start_named(c, t.vehicle.start);
    guard start != course::NO_START else { abort(str("tuning: vehicle.start names no start of ", COURSE)); }
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let r, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    guard refusal.len == 0 else { abort(refusal); }
    var world = sim::create(t, c, r, boxes, start);
    defer sim::destroy(world);
    var scene = view::View { .. };
    view::create(scene, l, world, a, meshes);
    defer view::release(scene);
    guard c.props.len > 0 else { abort("render-check: the shipped course has no props to draw"); }
    return game_draws_its_4x4(scene, world) + game_draws_props_at_their_pose(scene, world);
}

fn game_draws_its_4x4(scene: view::View&, world: sim::Sim&) -> i64 {
    gfx::frame();
    view::draw(scene, world, 1.0, 0.0, false, free_camera::IDLE, camera::IDLE);
    let drawn = gfx::read_pixels(gfx::screen());
    // The same frame without the vehicle, whose parts are the view's first items.
    gfx::frame();
    render::draw(scene.renderer, scene.items[scene.first_target..scene.items.len], view::follow_view_projection(scene),
                 scene.follow.eye);
    let background = gfx::read_pixels(gfx::screen());
    return over_background("the game draws its 4x4", drawn, background, CAR_SHARE);
}

// A prop thrown into the air is drawn at its simulated pose half way between the last two steps, not where
// it was authored.
fn game_draws_props_at_their_pose(scene: view::View&, world: sim::Sim&) -> i64 {
    physics::set_linear_velocity(sim::prop_body(world, 0), float3 { 0.0, THROWN_SPEED, 0.0 });
    for _ in THROWN_STEPS { sim::step(world, command::IDLE); }
    gfx::frame();
    view::draw(scene, world, 0.5, 0.0, false, free_camera::IDLE, camera::IDLE);
    let drawn = scene.items[view::prop_item(scene, world, 0)].model;
    let simulated = render::model_matrix(sim::prop_pose(world, 0, 0.5));
    let authored = render::model_matrix(world.course.props[0].transform);
    var failures = 0;
    if drawn != simulated || drawn == authored {
        print("FAIL render-check: a prop is drawn at its simulated pose, not its authored one");
        failures++;
    } else {
        print("ok   render-check: a prop is drawn at its simulated pose, not its authored one");
    }
    return failures;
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

// A gridded surface seen square on, without perspective, `pixel` metres a pixel, so each pixel's footprint
// is known and the shader's filtered grid can be held pixel by pixel against the share of the pixel the
// lines cover, counted at FLAT_SAMPLES points across it. `right` and `down` are the world's axes along the
// screen, and `corner` the world point at its top left. The surface faces the eye and lies in a plane of
// the axis neither runs along, if it is a grid axis: that axis's lines then cross no part of it.
fn flat_grid_matches(name: const u8[:], right: float3, down: float3, corner: float3, pixel: f32, width: f32) -> i64 {
    let light = look::Light { toward: float3 { 0.0, 1.0, 0.0 }, ambient: 1.0, sky: float3_0, sky_tint: 0.0 };
    var r = render::create(light, look::Grid { color: float3_0, spacing: 1.0, line_width: width });
    defer render::release(r);
    let size = gfx::screen_size();
    // Twice the screen beyond each edge, so the surface covers it whole.
    let across = right * (pixel * size.x * 5.0);
    let along = down * (pixel * size.y * 5.0);
    let o = corner - (across + along) * 0.2;
    let toward_eye = cross(down, right);
    var corners: mesh::Vertex[>..] = [];
    for p in [o, o + along, o + across + along, o, o + across + along, o + across] {
        corners.push(mesh::Vertex { pos: p, normal: toward_eye });
    }
    let surface = render::upload(corners);
    defer render::release(surface);
    let items: render::Item[1] = [render::Item { mesh: surface, model: render::moved(float3_0),
                                                 color: float4 { GRID_GROUND, GRID_GROUND, GRID_GROUND, 1.0 },
                                                 see_through: false, gridded: true }];
    gfx::frame();
    render::draw(r, items, square_on(right, down, corner, pixel, size), corner + toward_eye);
    let px = gfx::read_pixels(gfx::screen());

    let x_columns = axis_covers(corner.x, right.x * pixel, size.x, width);
    let x_rows = axis_covers(corner.x, down.x * pixel, size.y, width);
    let z_columns = axis_covers(corner.z, right.z * pixel, size.x, width);
    let z_rows = axis_covers(corner.z, down.z * pixel, size.y, width);
    var worst = 0.0;
    var darkest = 1.0;
    var lightest = 0.0;
    for y in size.y {
        for x in size.x {
            let cx = x_columns[x] + x_rows[y];
            let cz = z_columns[x] + z_rows[y];
            let expected = GRID_GROUND * (1.0 - (cx + cz - cx * cz));
            let seen = render::decoded(px[(y * size.x + x) * 4 + 1] / 255.0) as f64;
            worst = max(worst, abs(seen - expected));
            darkest = min(darkest, seen);
            lightest = max(lightest, seen);
        }
    }
    guard worst <= FLAT_TOLERANCE else {
        print(str("FAIL render-check: ", name, ": a pixel is off the lines' share of it by ", worst,
                  " of the full linear range"));
        return 1;
    }
    print(str("ok   render-check: ", name, ", within ", worst, " of the lines' share of each pixel, from ", darkest,
              " to ", lightest));
    return 0;
}

// World to clip space for `flat_grid_matches`: `corner` at the screen's top left, `right` and `down` along
// it at `pixel` metres a pixel, and every point at the middle depth.
fn square_on(right: float3, down: float3, corner: float3, pixel: f32, size: int2) -> float4x4 {
    let sx = 2.0 / (pixel * size.x);
    let sy = 2.0 / (pixel * size.y);
    return [float4 { right.x * sx, -down.x * sy, 0.0, 0.0 }, float4 { right.y * sx, -down.y * sy, 0.0, 0.0 },
            float4 { right.z * sx, -down.z * sy, 0.0, 0.0 },
            float4 { -1.0 - dot(corner, right) * sx, 1.0 + dot(corner, down) * sy, 0.5, 1.0 }];
}

// The lines' share of each of `count` pixels along a screen edge, whose centres lie at `start` plus
// `step` times the pixel's index and a half along one grid axis, in cells of a metre. A `step` of 0 means
// the axis does not change along that edge, and its share is left to the other edge's.
fn axis_covers(start: f32, step: f32, count: i64, width: f32) -> f64[] {
    var covers: f64[>..] = [];
    for i in count {
        covers.push(if step == 0.0 { 0.0 } else { counted_cover(start + step * (i + 0.5), abs(step), width) });
    }
    return covers;
}

// The share of a footprint `footprint` cells wide around `u` that the lines cover, by counting points, as
// the shader means it: lines under a footprint wide drawn a footprint wide and as much fainter, and the
// share easing to the lines' own as the footprint grows from half a cell to a whole.
fn counted_cover(u: f64, footprint: f64, width: f64) -> f64 {
    let drawn = min(max(width, footprint), 1.0);
    var inside = 0;
    for k in FLAT_SAMPLES {
        let t = u + footprint * ((k + 0.5) / FLAT_SAMPLES - 0.5);
        if abs(t - floor(t + 0.5)) < drawn * 0.5 { inside++; }
    }
    let sampled = inside as f64 / FLAT_SAMPLES * width / drawn;
    let fade = clamp(2.0 * footprint - 1.0, 0.0, 1.0);
    return sampled + (width - sampled) * fade;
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
