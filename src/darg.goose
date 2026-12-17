// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The windowed entry point: polls devices into commands, steps the simulation at its fixed rate and
// draws what it holds. It opens driving the 4x4 at the start the tuning names; Tab switches to the free
// camera over the course and back, F1 shows the overlay and F5 reads the tuning again. `mise run run`
// starts it; after `--`:
//   --frames N            stop after N frames
//   --screenshot PATH     save the last frame drawn as a PNG
//   --tuning-override P   lay the partial tuning at P over content/tuning.json (content::overridden)
//   --script P            drive by the script at P (script.goose) instead of the devices
//   --overlay             open with the overlay shown
//
// The packages are pinned here and in tests.goose, and `mise run pins` checks that the two agree.
// gfx is Goose's blessed `v5` tag, as a commit because a tag can move.

import gfx from "github.com/aardappel/goose_gfx@73c712244c647d399330fbb774eab91db96da8af";
import physics from "github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f";

import assembly;
import bindings;
import camera;
import car;
import chase_bindings;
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
import overlay;
import rig;
import script;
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
let OVERLAY_KEY = "F1";
let RELOAD_KEY = "F5";
let USAGE = "usage: darg [--frames N] [--screenshot PATH] [--tuning-override PATH] [--script PATH] [--overlay]";

struct Options {
    frames:          i64,
    overlay:         bool,
    screenshot:      u8[..256],
    tuning_override: u8[..256],
    script:          u8[..256],
}

// How a drive ended: the window closed or Escape pressed, the frames asked for drawn, or the tuning read
// again and found drivable.
enum Ending { Quit, Reload { tuning: tuning::Tuning } }

// What carries over from one drive to the next as the tuning is read again.
struct Session {
    options: Options,
    look:    look::Look,
    script:  script::Script,
    shown:   overlay::Overlay,
    drawn:   i64,
    reload:  u8[..512],  // what the last reload said
}

fn main() {
    let options = parse_options(args());

    let t, tuning_err = tuning::read_overridden(DEFAULT_TUNING, options.tuning_override);
    guard tuning_err.len == 0 else { abort(tuning_err); }
    let l, look_err = look::read(DEFAULT_LOOK);
    guard look_err.len == 0 else { abort(look_err); }
    var c = course::Course { .. };
    let course_err = course_load::read(DEFAULT_COURSE, c);
    guard course_err.len == 0 else { abort(course_err); }
    let undrivable = refusal_of(t, c);
    guard undrivable.len == 0 else { abort(undrivable); }
    var played = default<script::Script>();
    if options.script.len > 0 {
        let s, script_err = script::read(options.script);
        guard script_err.len == 0 else { abort(script_err); }
        played = s;
    }

    guard gfx::open(TITLE, WINDOW_WIDTH, WINDOW_HEIGHT, gfx::WINDOW_RESIZABLE) else {
        abort(str("gfx: ", gfx::error()));
    }
    defer gfx::close();
    var session = Session { options: options, look: l, script: played, shown: overlay::create(options.overlay), drawn: 0,
                            reload: "none yet" };
    defer overlay::release(session.shown);

    var in_force = t;
    var quit = false;
    while !quit {
        match drive(session, in_force, c) {
            Quit => { quit = true; },
            Reload r => {
                in_force = r.tuning;
                session.reload = said("read again");
            },
        }
    }

    if options.screenshot.len > 0 {
        guard gfx::screenshot(options.screenshot) else { abort(str("gfx: ", gfx::error())); }
    }
}

// Why tuning `t` cannot be driven on course `c` (a start or a blueprint that is not there), or empty if it
// can: what drive() builds from it, built and let go.
fn refusal_of(t: tuning::Tuning, c: const course::Course&) -> u8[] {
    guard course::start_named(c, t.vehicle.start) != course::NO_START else { return no_start(); }
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let _, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    return refusal;
}

fn no_start() -> u8[] {
    return str("tuning: vehicle.start names no start of ", DEFAULT_COURSE);
}

// Drives the 4x4 on course `c` under tuning `t`, which refusal_of has passed, until the session ends or
// the tuning is read again. A reload is checked whole before this drive is let go, so a refused one leaves
// it as it was.
fn drive(session: Session&, t: tuning::Tuning, c: const course::Course&) -> Ending {
    let start = course::start_named(c, t.vehicle.start);
    guard start != course::NO_START else { abort(no_start()); }
    var v = vehicle::Vehicle { .. };
    var a = assembly::Assembly { .. };
    var meshes = glb::Meshes { .. };
    var boxes: mass::Box[>..] = [];
    let r, refusal = rig::read(v, a, meshes, boxes, t.vehicle);
    guard refusal.len == 0 else { abort(refusal); }

    var world = sim::create(t, c, r, boxes, start);
    defer sim::destroy(world);
    var clock = stepper::create(t.step_hz);
    var scene = view::View { .. };
    view::create(scene, session.look, world, a, meshes);
    defer view::release(scene);
    // The free camera may hold the mouse; the next drive starts out of it.
    defer devices::release_mouse();

    let options = session.options;
    // A scripted run is the script's alone: it gives every command the simulation gets, frame by whole
    // frame, and nothing restarts it; the view's keys stay live, as they change nothing simulated.
    let scripted = options.script.len > 0;
    var pace = stepper::paced(t.step_hz, max(session.script.frame_hz, 1));
    // Driving, the devices drive the 4x4 and the follow camera trails it; inspecting, they fly the free
    // camera and the 4x4 is left idle.
    var inspecting = false;
    var steer = bindings::KeySteer { value: 0.0 };
    var resetting = false;
    var pause = stepper::Pause { resuming: false };
    // The last command a step ran under, which the overlay shows while paused: the window's losing focus
    // releases every held key, so the devices would show nothing.
    var last_stepped_cmd = command::IDLE;
    while gfx::frame() {
        if gfx::key_pressed("Escape") { return Ending.Quit; }
        if gfx::key_pressed(SWITCH_KEY) {
            inspecting = !inspecting;
            if !inspecting { devices::release_mouse(); }
        }
        if gfx::key_pressed(OVERLAY_KEY) { session.shown.shown = !session.shown.shown; }
        if !scripted && gfx::key_pressed(RELOAD_KEY) {
            let next, err = tuning::read_overridden(DEFAULT_TUNING, options.tuning_override);
            let refusal: u8[>..] = if err.len > 0 { copy(err) } else { refusal_of(next, c) };
            if refusal.len == 0 { return Ending.Reload { tuning: next }; }
            session.reload = said(refusal);
        }
        let frame = stepper::frame(pause, scripted, gfx::focused(), if scripted { 1.0 / session.script.frame_hz } else { gfx::delta_time() });
        let seconds = frame.seconds;
        let cmd = if scripted {
            script::command_at(session.script, pace.frame)
        } else if frame.paused {
            last_stepped_cmd
        } else if inspecting {
            command::IDLE
        } else {
            bindings::to_command(devices::poll(), t.input, steer, car::speed(world.car), seconds as f32)
        };
        let look_cmd = if inspecting {
            free_camera_bindings::to_command(devices::poll_free_camera(), session.look.free_camera, t.input, seconds as f32)
        } else {
            free_camera::IDLE
        };
        let chase_cmd = if inspecting {
            camera::IDLE
        } else {
            chase_bindings::to_command(devices::poll_chase(), session.look.camera, t.input.stick_deadzone, seconds as f32)
        };
        // A press is one frame's; a frame too short for a step keeps it for the next step.
        resetting = resetting || cmd.reset;
        let steps = if scripted { stepper::advance_paced(pace) } else if frame.paused { 0 } else { stepper::advance(clock, seconds) };
        for _ in steps {
            var stepped = cmd;
            stepped.reset = resetting;
            sim::step(world, stepped);
            last_stepped_cmd = cmd;
            last_stepped_cmd.reset = false;
            resetting = false;
        }
        let alpha = if scripted { stepper::paced_alpha(pace) } else { stepper::alpha(clock) };
        view::draw(scene, world, alpha, seconds as f32, inspecting, look_cmd, chase_cmd);
        overlay::draw(session.shown, world, cmd, frame.paused, files(options), session.reload);
        session.drawn++;
        if session.drawn == options.frames { return Ending.Quit; }
    }
    return Ending.Quit;
}

// The tuning files in force.
fn files(options: Options) -> u8[] {
    guard options.tuning_override.len > 0 else { return DEFAULT_TUNING; }
    return str(DEFAULT_TUNING, " + ", options.tuning_override);
}

// Each option is a flag and its value, but for --overlay; anything else stops the program with the usage.
fn parse_options(argv: u8[:][:]) -> Options {
    var options = Options { frames: -1, overlay: false, screenshot: "", tuning_override: "", script: "" };
    var i = 1;
    while i < argv.len {
        let flag = argv[i];
        if flag == "--overlay" {
            options.overlay = true;
            i++;
            continue;
        }
        guard i + 1 < argv.len else { abort(USAGE); }
        let value = argv[i + 1];
        if flag == "--frames" {
            let n, ok = parse_int(value);
            guard ok && n > 0 else { abort("--frames takes a whole number above 0"); }
            options.frames = n;
        } else if flag == "--screenshot" {
            options.screenshot = path_option(flag, value);
        } else if flag == "--tuning-override" {
            options.tuning_override = path_option(flag, value);
        } else if flag == "--script" {
            options.script = path_option(flag, value);
        } else {
            abort(USAGE);
        }
        i += 2;
    }
    return options;
}

// A message as the session keeps it, cut to its room.
fn said(text: const u8[:]) -> u8[..512] {
    var kept: u8[..512] = "";
    kept.append(text[0..min(text.len, 512)]);
    return kept;
}

fn path_option(flag: const u8[:], value: u8[:]) -> u8[..256] {
    guard value.len > 0 && value.len <= 256 else { abort(str(flag, " takes a path of 1 to 256 characters")); }
    var kept: u8[..256] = "";
    kept.append(value);
    return kept;
}
