// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The frame clock's stepper and the device bindings: the two ways into the simulation, and the
// reason it never has to look at either.

namespace input_tests;

import bindings;
import chase_bindings;
import car;
import command;
import course;
import host;
import look;
import math;
import script;
import sim;
import tests.fixtures;
import tests.harness;
import stepper;
import tuning;

let STEP_HZ = 60;
// A frame of exactly two and a half steps, so no rounding decides the count.
let TWO_AND_A_HALF_STEPS = 2.5 / STEP_HZ as f64;
let THREE_QUARTERS_OF_A_STEP = 0.75 / STEP_HZ as f64;
let TOLERANCE: f32 = 0.0001;

fn run() {
    steps_follow_the_frame_clock();
    a_stall_is_capped();
    paced_frames_step_their_time();
    an_unfocused_host_stands_still();
    a_paused_host_keeps_the_command_it_last_stepped();
    bindings_merge_devices();
    chase_bindings_turn_and_zoom();
    scripts_give_their_commands();
}

// Ten segments of a tenth of a second, whose sum in floating point falls short of a second, then one more.
let TENTHS = "{\"frame_hz\": 60, \"segments\": [{\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.1, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 1.0, \"throttle\": 0.0, \"brake\": 1.0, \"handbrake\": 0.0, \"steer\": 0.0}]}";
let SCRIPT = "{\"frame_hz\": 60, \"segments\": [{\"seconds\": 1.0, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.5, \"throttle\": 0.0, \"brake\": 0.5, \"handbrake\": 1.0, \"steer\": -1.0}]}";
let SHIPPED_SCRIPTS = ["content/scripts/corner", "content/scripts/jump"];
let CORNER_FRAME_HZ = 60;
// The shipped corner's run-up, in seconds: its first segment.
let CORNER_RUN_UP: f64 = 3.0;

// A host frame as the window's loop takes it (darg.goose), through the shared `host` functions: a frame of the length
// the clock reports, focused or not, the devices read for it only when they are its source.
struct Host {
    clock: stepper::Stepper,
    pace:  stepper::Paced,
    pause: stepper::Pause,
    steer: bindings::Steer,
    held:  host::Held,
    input: tuning::Input,
    steps: i64,
    // What the last frame ran under.
    last:  command::Command,
    world: sim::Sim,
}

// The keys down in a frame: throttle, steer right and the handbrake, or none.
fn keys(down: bool) -> bindings::Readings {
    return bindings::Readings { forward: down, back: false, left: false, right: down, handbrake: down, reset: false,
                                stick_x: 0.0, accelerate: 0.0, brake: 0.0 };
}

fn host_frame(h: Host&, scripted: bool, focused: bool, reported: f64, down: bool) -> stepper::Frame {
    let frame = stepper::frame(h.pause, scripted, focused, reported);
    let source = host::source(scripted, frame, false);
    let devices = if source == host::Source.Devices {
        bindings::to_command(keys(down), h.input, h.steer, sim::feedback(h.world), frame.seconds as f32)
    } else {
        command::IDLE
    };
    let cmd = host::command_of(source, h.held, command::IDLE, devices);
    let steps = host::steps_of(scripted, frame, h.pace, h.clock);
    host::run(h.world, h.held, cmd, steps);
    h.steps += steps;
    h.last = cmd;
    return frame;
}

// Losing focus stops the steps and the smoothing: a minute unfocused runs none, and the first focused frame after
// it, which the frame clock reports as the whole minute, runs none either and leaves the key steer where it was,
// so regaining focus is no burst of catch-up steps and no jump. The frames after it are the clock's again; a
// scripted run takes its own frames whether the window is focused or not.
fn an_unfocused_host_stands_still() {
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads: ", err), err.len == 0);
    let t = fixtures::read_tuning();
    var h = a_host(t, c, course::start_named(c, t.vehicle.start));
    defer sim::destroy(h.world);
    let frame_seconds = 1.0 / 30.0;
    for _ in 6 { host_frame(h, false, true, frame_seconds, true); }
    harness::check("pause: focused frames of 1/30 s at 60 Hz run two steps each", h.steps == 12);
    let steer = h.steer.value;
    harness::check("pause: a key held steers", steer > 0.0);
    for _ in 120 {
        let frame = host_frame(h, false, false, 0.5, false);
        harness::check("pause: an unfocused frame is paused and counts for nothing", frame.paused && frame.seconds == 0.0);
    }
    harness::check("pause: a minute unfocused runs no steps", h.steps == 12);
    harness::check("pause: and moves no steer", h.steer.value == steer);
    let resumed = host_frame(h, false, true, 60.0, false);
    harness::check("pause: the first focused frame is not paused and counts for nothing", !resumed.paused && resumed.seconds == 0.0);
    harness::check("pause: it runs no catch-up steps", h.steps == 12);
    harness::check("pause: it leaves the steer where it was", h.steer.value == steer);
    let after = host_frame(h, false, true, frame_seconds, false);
    harness::check("pause: the frame after it is the clock's own", after.seconds == frame_seconds && h.steps == 14);
    var script_steps = 0;
    var p = stepper::Pause { resuming: false };
    for _ in 5 {
        let frame = stepper::frame(p, true, false, 0.25);
        harness::check("pause: a scripted run ignores the focus it has lost", !frame.paused && frame.seconds == 0.25);
        script_steps++;
    }
    harness::check("pause: a scripted run's unfocused frames leave nothing to resume from", !p.resuming && script_steps == 5);
}

// The overlay shows, through a pause, what the last step ran under: a throttle, steer and handbrake held, then the
// keys let go and the window unfocused, stay as the last step took them (the devices would read none), and are not
// replaced by the command of a frame that ran no step: a frame too short for one, just before the focus is lost.
fn a_paused_host_keeps_the_command_it_last_stepped() {
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("the fixture course loads: ", err), err.len == 0);
    let t = fixtures::read_tuning();
    var h = a_host(t, c, course::start_named(c, t.vehicle.start));
    defer sim::destroy(h.world);
    let frame_seconds = 1.0 / 30.0;
    for _ in 30 { host_frame(h, false, true, frame_seconds, true); }
    let held = h.held.stepped;
    harness::check("frozen: the keys held ran their throttle, steer and handbrake", held.throttle > 0.0 && held.steer > 0.0 && held.handbrake > 0.0);
    // The keys are let go in a frame too short for a step: its command is the devices', and no step ran under it.
    let steps = h.steps;
    let released = host_frame(h, false, true, 0.1 / STEP_HZ, false);
    harness::check("frozen: the frame too short for a step runs none", h.steps == steps && !released.paused);
    harness::check("frozen: and its command, the keys let go, is not the one the steps ran under", h.last.throttle == 0.0 && h.held.stepped == held);
    let paused = host_frame(h, false, false, 0.5, false);
    harness::check("frozen: the unfocused frame is paused", paused.paused);
    harness::check("frozen: it holds the throttle, the steer and the handbrake the last step ran under", h.last == held);
    for _ in 60 { host_frame(h, false, false, 0.5, false); }
    harness::check("frozen: and so does every frame of the thirty seconds after it", h.last == held && h.held.stepped == held);
    let steps_paused = h.steps;
    let resumed = host_frame(h, false, true, 60.0, false);
    harness::check("frozen: the first focused frame runs no step and leaves what the last one ran under",
                   !resumed.paused && resumed.seconds == 0.0 && h.steps == steps_paused && h.held.stepped == held);
    host_frame(h, false, true, frame_seconds, false);
    harness::check("frozen: then the keys let go are the steps' own", h.held.stepped.throttle == 0.0 && h.held.stepped.handbrake == 0.0);
    // A reset pressed in a frame too short for a step is kept for the next step, which takes it alone.
    host::run(h.world, h.held, command::Command { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.0, reset: true }, 0);
    harness::check("reset: a press in a frame with no step is kept", h.held.resetting);
    host::run(h.world, h.held, command::IDLE, 2);
    harness::check("reset: the next step takes it, and the one after has none", !h.held.resetting && !h.held.stepped.reset);
}

fn a_host(t: tuning::Tuning, c: const course::Course&, start: i64) -> Host {
    return Host { clock: stepper::create(STEP_HZ),
                  pace:  stepper::paced(STEP_HZ, 60), pause: stepper::Pause { resuming: false },
                  steer: bindings::centred(), held: host::held(), input: t.input, steps: 0, last: command::IDLE,
                  world: sim::create(t, c, fixtures::the_4x4(), fixtures::chassis_boxes(), start) };
}

// A script holds each segment's command for its frames, then gives none; the shipped ones and their
// tuning overrides load.
fn scripts_give_their_commands() {
    let s, err = script::load(SCRIPT);
    harness::check(str("script: a script loads: ", err), err.len == 0);
    harness::check("script: the first segment holds for its frames", script::command_at(s, 59).throttle == 1.0);
    let second = script::command_at(s, 60);
    harness::check("script: the second follows it from its first frame", second.throttle == 0.0 && second.brake == 0.5 && second.handbrake == 1.0 && second.steer == -1.0);
    harness::check("script: the second holds to its last frame", script::command_at(s, 89).brake == 0.5);
    let after = script::command_at(s, 90);
    harness::check("script: once run out it gives none", after.throttle == 0.0 && after.brake == 0.0 && after.steer == 0.0);
    let tenths, tenths_err = script::load(TENTHS);
    harness::check(str("script: ten tenths load: ", tenths_err), tenths_err.len == 0);
    harness::check("script: ten tenths of a second end on the second's frame",
                   script::command_at(tenths, 59).throttle == 1.0 && script::command_at(tenths, 60).brake == 1.0);
    harness::refuses(SCRIPT, "script: a steer beyond full lock", "\"steer\": -1.0", "\"steer\": -1.5", "segments[1].steer", script::load);
    harness::refuses(SCRIPT, "script: a segment of no time", "\"seconds\": 0.5", "\"seconds\": 0.0", "segments[1].seconds", script::load);
    harness::refuses(SCRIPT, "script: a segment shorter than a frame", "\"seconds\": 0.5", "\"seconds\": 0.001", "segments[1].seconds must last a frame", script::load);
    harness::refuses(SCRIPT, "script: a segment's unknown key", "\"seconds\": 1.0,", "\"seconds\": 1.0, \"reset\": true,", "segments[0].reset", script::load);
    harness::refuses(SCRIPT, "script: no frame rate", "\"frame_hz\": 60", "\"frame_hz\": 0", "frame_hz", script::load);
    for segments in ["false", "{}", "3"] {
        let _, scalar_err = script::load(str("{\"frame_hz\": 60, \"segments\": ", segments, "}"));
        harness::check(str("script: segments of ", segments, " are refused as not an array (", scalar_err, ")"),
                       find(scalar_err, "segments must be an array") >= 0);
    }
    for path in SHIPPED_SCRIPTS {
        let _, script_err = script::read(str(path, ".json"));
        let _, tuning_err = tuning::read_overridden("content/tuning.json", str(path, ".tuning.json"));
        harness::check(str("script: ", path, " and its tuning load: ", script_err, tuning_err), script_err.len == 0 && tuning_err.len == 0);
    }
    // The shipped corner turns in on the frame its run-up ends, not one later.
    let corner, _ = script::read("content/scripts/corner.json");
    let turn_in = (CORNER_RUN_UP * CORNER_FRAME_HZ) as i64;
    harness::check("script: the shipped corner runs up at 60 Hz", corner.frame_hz == CORNER_FRAME_HZ);
    harness::check("script: the shipped corner runs straight to its last run-up frame", script::command_at(corner, turn_in - 1).steer == 0.0);
    harness::check("script: the shipped corner turns in on the frame its run-up ends", script::command_at(corner, turn_in).steer != 0.0);
}

// The chase camera's bindings: a drag turns the vehicle on the screen as the showroom's does, the stick
// turns the camera its way, the wheel and the stick zoom, and a resting stick asks nothing.
fn chase_bindings_turn_and_zoom() {
    let l, _ = look::read(fixtures::LOOK_PATH);
    let t = l.camera;
    let seconds: f32 = 0.5;
    let resting = chase_bindings::Readings { drag: float2_0, wheel: 0.0, stick: float2 { 0.1, -0.1 }, recentre: false };
    let idle = chase_bindings::to_command(resting, t, 0.15, seconds);
    harness::check("chase: a stick within its deadzone asks nothing", idle.turn_degrees == 0.0 && idle.zoom_steps == 0.0);
    let dragged = chase_bindings::Readings { drag: float2 { 10.0, 0.0 }, wheel: 2.0, stick: float2_0, recentre: false };
    let by_mouse = chase_bindings::to_command(dragged, t, 0.15, seconds);
    harness::check("chase: a drag to the right takes the camera round to the vehicle's left",
                   abs(by_mouse.turn_degrees + 10.0 * t.degrees_per_pixel) < TOLERANCE && by_mouse.zoom_steps == 2.0);
    let pushed = chase_bindings::Readings { drag: float2_0, wheel: 0.0, stick: float2 { 1.0, -1.0 }, recentre: true };
    let by_stick = chase_bindings::to_command(pushed, t, 0.15, seconds);
    harness::check("chase: the stick right takes the camera round to the vehicle's right at its rate",
                   abs(by_stick.turn_degrees - t.stick_degrees_per_second * seconds) < TOLERANCE);
    harness::check("chase: the stick up zooms in at its rate", abs(by_stick.zoom_steps - t.stick_steps_per_second * seconds) < TOLERANCE);
    harness::check("chase: the recentre press passes through", by_stick.recentre);
}

fn steps_follow_the_frame_clock() {
    var s = stepper::create(STEP_HZ);
    harness::check("a frame of two and a half steps runs two", stepper::advance(s, TWO_AND_A_HALF_STEPS) == 2);
    harness::check("the half step is carried as alpha", abs(stepper::alpha(s) - 0.5) < TOLERANCE);
    harness::check("the carried half step and three quarters of another make one more",
                   stepper::advance(s, THREE_QUARTERS_OF_A_STEP) == 1);
    harness::check("an empty frame runs no steps", stepper::advance(s, 0.0) == 0);
}

fn a_stall_is_capped() {
    var s = stepper::create(STEP_HZ);
    harness::check("a ten second stall runs only the capped steps",
                   stepper::advance(s, 10.0) == stepper::MAX_STEPS_PER_FRAME);
    harness::check("the dropped time is not carried", stepper::alpha(s) == 0.0);
}

// A scripted run's frames step their whole time, however few frames a second they are, and over a second
// run exactly a second's steps.
fn paced_frames_step_their_time() {
    var slow = stepper::paced(240, 10);
    harness::check("paced: a 10 Hz frame at 240 Hz runs 24 steps, past the stall cap", stepper::advance_paced(slow) == 24);
    harness::check("paced: and leaves nothing over", stepper::paced_alpha(slow) == 0.0);
    var uneven = stepper::paced(240, 50);
    var steps = 0;
    for _ in 50 { steps += stepper::advance_paced(uneven); }
    harness::check("paced: fifty 50 Hz frames at 240 Hz run 240 steps", steps == 240);
    var first = stepper::paced(240, 50);
    harness::check("paced: the first 50 Hz frame runs 4 steps", stepper::advance_paced(first) == 4);
    harness::check("paced: and carries four fifths of a step as alpha", abs(stepper::paced_alpha(first) - 0.8) < TOLERANCE);
}

let INPUT = tuning::Input {
    stick_deadzone:   0.2,
    trigger_deadzone: 0.1,
    steer_seconds:    0.5,
    centre_seconds:   0.25,
    half_lock_speed:  20.0,
    steering_aid:     tuning::SteeringAid.Off,
    aid_window:       3.0,
    aid_speed:        3.0,
};
let FRAME: f32 = 1.0 / 60.0;

// What the car says of itself going straight at `speed` on the ground, its wheels' lock half a radian.
fn at_speed(speed: f32) -> command::Feedback {
    return command::Feedback { speed: speed, front_course: 0.0, front_grounded: true, lock: 0.5 };
}

// One frame of `r` from a centred keyboard steer, standing still.
fn once(r: bindings::Readings) -> command::Command {
    var held = bindings::centred();
    return bindings::to_command(r, INPUT, held, at_speed(0.0), FRAME);
}

// The keyboard's steer after `frames` frames of `r` at `speed`, from `held`.
fn steer_after(r: bindings::Readings, held: bindings::Steer&, speed: f32, frames: i64) -> f32 {
    var last: f32 = 0.0;
    for _ in frames { last = bindings::to_command(r, INPUT, held, at_speed(speed), FRAME).steer; }
    return last;
}

fn bindings_merge_devices() {
    let keys = once(bindings::Readings { forward: true, .. });
    let gamepad = once(bindings::Readings { accelerate: 1.0, stick_x: 1.0, .. });
    harness::check("the forward key and a full trigger are full throttle", keys.throttle == 1.0 && gamepad.throttle == 1.0);
    harness::check("a full stick steers fully right", gamepad.steer == 1.0);

    harness::check("a stick inside the deadzone steers nothing", once(bindings::Readings { stick_x: 0.15, .. }).steer == 0.0);
    harness::check("outside the deadzone the stick rescales from zero",
                   abs(once(bindings::Readings { stick_x: 0.6, .. }).steer - 0.5) < TOLERANCE);
    harness::check("a resting trigger inside its deadzone does nothing",
                   once(bindings::Readings { accelerate: 0.08, brake: 0.08, .. }).throttle == 0.0);
    harness::check("a trigger past its deadzone rescales from zero",
                   abs(once(bindings::Readings { brake: 0.55, .. }).brake - 0.5) < TOLERANCE);

    let both = once(bindings::Readings { forward: true, back: true, accelerate: 1.0, brake: 1.0, stick_x: -1.0, .. });
    harness::check("keys and gamepad pushing the same way stay within the command's range",
                   both.throttle == 1.0 && both.brake == 1.0 && both.steer == -1.0);
    harness::check("the brake is its own pedal, not a negative throttle",
                   once(bindings::Readings { back: true, .. }).throttle == 0.0);
    let pressed = once(bindings::Readings { handbrake: true, reset: true, .. });
    harness::check("the handbrake and reset readings pass through", pressed.handbrake == 1.0 && pressed.reset);

    let idle = once(bindings::Readings { .. });
    harness::check("no input is the idle command", idle.throttle == command::IDLE.throttle && idle.brake == command::IDLE.brake
                   && idle.steer == command::IDLE.steer && !idle.reset);
    keys_steer_at_a_rate();
}

// A held key turns to the lock over the steering time, less of it at speed, and lets go faster.
fn keys_steer_at_a_rate() {
    let right = bindings::Readings { right: true, .. };
    var held = bindings::centred();
    let first = steer_after(right, held, 0.0, 1);
    harness::check("one frame of a steer key turns one frame's share of the lock", abs(first - FRAME / INPUT.steer_seconds) < TOLERANCE);
    let halfway = steer_after(right, held, 0.0, 14);
    harness::check("a quarter second of it turns half the lock", abs(halfway - 0.5) < TOLERANCE);
    harness::check("held long, standing still, it reaches the whole lock", steer_after(right, held, 0.0, 60) == 1.0);
    harness::check("let go, it is back at centre in the centring time",
                   abs(steer_after(bindings::Readings { .. }, held, 0.0, 15)) < TOLERANCE);

    var fast = bindings::centred();
    harness::check("at the half-lock speed a held key reaches half the lock",
                   abs(steer_after(right, fast, INPUT.half_lock_speed, 120) - 0.5) < TOLERANCE);
    var across = bindings::centred();
    across.value = 1.0;
    let flicked = steer_after(bindings::Readings { left: true, .. }, across, 0.0, 1);
    harness::check("turning the other way it leaves the lock at the centring rate",
                   abs(flicked - (1.0 - FRAME / INPUT.centre_seconds)) < TOLERANCE);
}
