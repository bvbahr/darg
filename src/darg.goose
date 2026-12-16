// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The windowed entry point: polls devices into commands, steps the simulation at its fixed rate and
// draws what it holds. `mise run run` starts it; `-- --frames N` stops after N frames, and
// `-- --screenshot PATH` saves the last frame drawn as a PNG.
//
// The packages are pinned here and in tests.goose, and `mise run pins` checks that the two agree.
// gfx is Goose's blessed `v5` tag, as a commit because a tag can move.

import gfx from "github.com/aardappel/goose_gfx@73c712244c647d399330fbb774eab91db96da8af";
import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import bindings;
import course;
import course_load;
import devices;
import look;
import os;
import sim;
import stepper;
import tuning;
import view;

let TITLE = "darg";
let WINDOW_WIDTH = 1280;
let WINDOW_HEIGHT = 720;
let DEFAULT_TUNING = "content/tuning.json";
let DEFAULT_LOOK = "content/look.json";
let DEFAULT_COURSE = "content/course/course.json";
let USAGE = "usage: darg [--frames N] [--screenshot PATH]";

struct Options { frames: i64, screenshot: u8[>..] }

fn main() {
    let options = parse_options(args());

    let t, tuning_err = tuning::read(DEFAULT_TUNING);
    guard tuning_err.len == 0 else { abort(tuning_err); }
    let l, look_err = look::read(DEFAULT_LOOK);
    guard look_err.len == 0 else { abort(look_err); }
    var c = course::Course { .. };
    let course_err = course_load::read(DEFAULT_COURSE, c);
    guard course_err.len == 0 else { abort(course_err); }

    guard gfx::open(TITLE, WINDOW_WIDTH, WINDOW_HEIGHT, gfx::WINDOW_RESIZABLE) else {
        abort(str("gfx: ", gfx::error()));
    }
    defer gfx::close();

    var world = sim::create(t, c);
    defer sim::destroy(world);
    var clock = stepper::create(t.step_hz);
    var scene = view::create(l, world);
    defer view::release(scene);

    var drawn = 0;
    while gfx::frame() {
        if gfx::key_pressed("Escape") { break; }
        let cmd = bindings::to_command(devices::poll(), t.input);
        let seconds = gfx::delta_time();
        for _ in stepper::advance(clock, seconds) { sim::step(world, cmd); }
        view::draw(scene, world, stepper::alpha(clock), seconds as f32);
        drawn++;
        if drawn == options.frames { break; }
    }

    if options.screenshot.len > 0 {
        guard gfx::screenshot(options.screenshot) else { abort(str("gfx: ", gfx::error())); }
    }
}

// Each option is a flag and its value; anything else stops the program with the usage.
fn parse_options(argv: u8[:][:]) -> Options {
    var options = Options { frames: -1, screenshot: [] };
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
        } else {
            abort(USAGE);
        }
        i += 2;
    }
    return options;
}
