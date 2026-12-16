// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The windowed entry point: polls devices into commands, steps the simulation at its fixed rate and
// draws what it holds. It opens driving the 4x4 at the start the tuning names; Tab switches to the free
// camera over the course and back. `mise run run` starts it; `-- --frames N` stops after N frames, and
// `-- --screenshot PATH` saves the last frame drawn as a PNG.
//
// The packages are pinned here and in tests.goose, and `mise run pins` checks that the two agree.
// gfx is Goose's blessed `v5` tag, as a commit because a tag can move.

import gfx from "github.com/aardappel/goose_gfx@73c712244c647d399330fbb774eab91db96da8af";
import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import assembly;
import bindings;
import car;
import command;
import course;
import course_load;
import devices;
import exception;
import free_camera;
import free_camera_bindings;
import glb;
import look;
import mass;
import os;
import rig;
import sim;
import stepper;
import tuning;
import vehicle;
import view;

let TITLE = "darg";
let WINDOW_WIDTH = 1280;
let WINDOW_HEIGHT = 720;
let DEFAULT_TUNING = "content/tuning.json";
let DEFAULT_LOOK = "content/look.json";
let DEFAULT_COURSE = "content/course/course.json";
// Switches between driving the 4x4 and flying the free camera.
let SWITCH_KEY = "Tab";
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

    let start = course::start_named(c, t.vehicle.start);
    guard start != course::NO_START else { abort(str("tuning: vehicle.start names no start of ", DEFAULT_COURSE)); }
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let r, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    guard refusal.len == 0 else { abort(refusal); }

    guard gfx::open(TITLE, WINDOW_WIDTH, WINDOW_HEIGHT, gfx::WINDOW_RESIZABLE) else {
        abort(str("gfx: ", gfx::error()));
    }
    defer gfx::close();

    var world = sim::create(t, c, r, boxes, start);
    defer sim::destroy(world);
    var clock = stepper::create(t.step_hz);
    var scene = view::View { .. };
    view::create(scene, l, world, a, meshes);
    defer view::release(scene);

    // Driving, the devices drive the 4x4 and the follow camera trails it; inspecting, they fly the free
    // camera and the 4x4 is left idle.
    var inspecting = false;
    var steer = bindings::KeySteer { value: 0.0 };
    var drawn = 0;
    while gfx::frame() {
        if gfx::key_pressed("Escape") { break; }
        if gfx::key_pressed(SWITCH_KEY) {
            inspecting = !inspecting;
            if !inspecting { devices::release_mouse(); }
        }
        let seconds = gfx::delta_time();
        let cmd = if inspecting {
            command::IDLE
        } else {
            bindings::to_command(devices::poll(), t.input, steer, car::speed(world.car), seconds as f32)
        };
        let look_cmd = if inspecting {
            free_camera_bindings::to_command(devices::poll_free_camera(), l.free_camera, t.input, seconds as f32)
        } else {
            free_camera::IDLE
        };
        for _ in stepper::advance(clock, seconds) { sim::step(world, cmd); }
        view::draw(scene, world, stepper::alpha(clock), seconds as f32, inspecting, look_cmd);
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
