// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The windowed entry point: polls devices into commands, steps the simulation at its fixed rate and
// draws what it holds. `mise run run` starts it; `-- --frames N` stops after N frames.
//
// The packages are pinned here and in tests.goose, and `mise run pins` checks that the two agree.
// gfx is Goose's blessed `v5` tag, as a commit because a tag can move.

import gfx from "github.com/aardappel/goose_gfx@73c712244c647d399330fbb774eab91db96da8af";
import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import bindings;
import devices;
import os;
import sim;
import stepper;
import tuning;
import view;

let TITLE = "darg";
let WINDOW_WIDTH = 1280;
let WINDOW_HEIGHT = 720;
let DEFAULT_TUNING = "content/tuning.json";

fn main() {
    var frames = -1;
    let argv = args();
    if argv.len == 3 && argv[1] == "--frames" {
        let n, ok = parse_int(argv[2]);
        guard ok else { abort("--frames takes a whole number"); }
        frames = n;
    }

    let t, err = tuning::read(DEFAULT_TUNING);
    guard err.len == 0 else { abort(err); }

    guard gfx::open(TITLE, WINDOW_WIDTH, WINDOW_HEIGHT, gfx::WINDOW_RESIZABLE) else {
        abort(str("gfx: ", gfx::error()));
    }
    defer gfx::close();

    var world = sim::create(t);
    defer sim::destroy(world);
    var clock = stepper::create(t.step_hz);

    var drawn = 0;
    while gfx::frame() {
        if gfx::key_pressed("Escape") { break; }
        let cmd = bindings::to_command(devices::poll(), t.input);
        for _ in stepper::advance(clock, gfx::delta_time()) { sim::step(world, cmd); }
        view::draw(world, stepper::alpha(clock));
        drawn++;
        if drawn == frames { break; }
    }
}
