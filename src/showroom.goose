// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The showroom's windowed entry point: assembles the vehicle content/showroom.json names from the pinned
// sources and shows it standing still, to be looked over with the mouse: drag to turn round it, the wheel
// to zoom. `mise run showroom` starts it; `-- --yaw D --pitch D` starts it from that bearing and
// elevation in degrees, `-- --frames N` stops after N frames, and `-- --screenshot PATH` saves the last
// frame drawn as a PNG.
//
// The packages are pinned here as in darg.goose and tests.goose, and `mise run pins` checks that they agree.

import gfx from "github.com/aardappel/goose_gfx@73c712244c647d399330fbb774eab91db96da8af";
import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import assembly;
import devices;
import exception;
import glb;
import look;
import orbit;
import os;
import showroom_view;
import sources;
import stage;
import vehicle;

let TITLE = "darg showroom";
let WINDOW_WIDTH = 1280;
let WINDOW_HEIGHT = 720;
let DEFAULT_STAGE = "content/showroom.json";
let DEFAULT_LOOK = "content/look.json";
let USAGE = "usage: showroom [--frames N] [--screenshot PATH] [--yaw DEGREES] [--pitch DEGREES]";

struct Options { frames: i64, yaw: f32, pitch: f32, screenshot: u8[>..] }

fn main() {
    let st, stage_err = stage::read(DEFAULT_STAGE);
    guard stage_err.len == 0 else { abort(stage_err); }
    let l, look_err = look::read(DEFAULT_LOOK);
    guard look_err.len == 0 else { abort(look_err); }
    let options = parse_options(args(), st.orbit);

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

    guard gfx::open(TITLE, WINDOW_WIDTH, WINDOW_HEIGHT, gfx::WINDOW_RESIZABLE) else {
        abort(str("gfx: ", gfx::error()));
    }
    defer gfx::close();

    var sr = showroom_view::Showroom { .. };
    showroom_view::create(sr, l, st, a, meshes, v);
    defer showroom_view::release(sr);
    orbit::aim(sr.orbit, options.yaw, options.pitch);

    var drawn = 0;
    while gfx::frame() {
        if gfx::key_pressed("Escape") { break; }
        let pointer = devices::pointer();
        orbit::drag(sr.orbit, pointer.drag);
        orbit::zoom(sr.orbit, pointer.wheel);
        showroom_view::draw(sr);
        drawn++;
        if drawn == options.frames { break; }
    }

    if options.screenshot.len > 0 {
        guard gfx::screenshot(options.screenshot) else { abort(str("gfx: ", gfx::error())); }
    }
}

// Each option is a flag and its value; anything else stops the program with the usage. The bearing and
// elevation not given are the orbit's own.
fn parse_options(argv: u8[:][:], t: orbit::Tuning) -> Options {
    var options = Options { frames: -1, screenshot: [], yaw: t.yaw_degrees, pitch: t.pitch_degrees };
    var i = 1;
    while i < argv.len {
        guard i + 1 < argv.len else { abort(USAGE); }
        let flag = argv[i];
        let value = argv[i + 1];
        if flag == "--frames" {
            let n, ok = parse_int(value);
            guard ok && n > 0 else { abort("--frames takes a whole number above 0"); }
            options.frames = n;
        } else if flag == "--screenshot" {
            options.screenshot.clear();
            options.screenshot.append(value);
        } else if flag == "--yaw" {
            options.yaw = degrees_option(flag, value);
        } else if flag == "--pitch" {
            options.pitch = degrees_option(flag, value);
        } else {
            abort(USAGE);
        }
        i += 2;
    }
    return options;
}

fn degrees_option(flag: const u8[:], value: u8[:]) -> f32 {
    let d, ok = parse_flt(value);
    guard ok && is_finite(d) else { abort(str(flag, " takes a number of degrees")); }
    return d as f32;
}
