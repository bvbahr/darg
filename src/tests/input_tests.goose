// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The frame clock's stepper and the device bindings: the two ways into the simulation, and the
// reason it never has to look at either.

namespace input_tests;

import bindings;
import chase_bindings;
import command;
import look;
import math;
import script;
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
    bindings_merge_devices();
    chase_bindings_turn_and_zoom();
    scripts_give_their_commands();
}

let SCRIPT = "{\"frame_hz\": 60, \"segments\": [{\"seconds\": 1.0, \"throttle\": 1.0, \"brake\": 0.0, \"handbrake\": 0.0, \"steer\": 0.0}, {\"seconds\": 0.5, \"throttle\": 0.0, \"brake\": 0.5, \"handbrake\": 1.0, \"steer\": -1.0}]}";
let SHIPPED_SCRIPTS = ["content/scripts/corner", "content/scripts/jump"];

// A script holds each segment's command for its time, then gives none; the shipped ones and their
// tuning overrides load.
fn scripts_give_their_commands() {
    let s, err = script::load(SCRIPT);
    harness::check(str("script: a script loads: ", err), err.len == 0);
    harness::check("script: the first segment holds for its time", script::command_at(s, 0.99).throttle == 1.0);
    let second = script::command_at(s, 1.2);
    harness::check("script: the second follows it", second.throttle == 0.0 && second.brake == 0.5 && second.handbrake == 1.0 && second.steer == -1.0);
    let after = script::command_at(s, 1.5);
    harness::check("script: once run out it gives none", after.throttle == 0.0 && after.brake == 0.0 && after.steer == 0.0);
    harness::refuses(SCRIPT, "script: a steer beyond full lock", "\"steer\": -1.0", "\"steer\": -1.5", "segments[1].steer", script::load);
    harness::refuses(SCRIPT, "script: a segment of no time", "\"seconds\": 0.5", "\"seconds\": 0.0", "segments[1].seconds", script::load);
    harness::refuses(SCRIPT, "script: a segment's unknown key", "\"seconds\": 1.0,", "\"seconds\": 1.0, \"reset\": true,", "segments[0].reset", script::load);
    harness::refuses(SCRIPT, "script: no frame rate", "\"frame_hz\": 60", "\"frame_hz\": 0", "frame_hz", script::load);
    for path in SHIPPED_SCRIPTS {
        let _, script_err = script::read(str(path, ".json"));
        let _, tuning_err = tuning::read_overridden("content/tuning.json", str(path, ".tuning.json"));
        harness::check(str("script: ", path, " and its tuning load: ", script_err, tuning_err), script_err.len == 0 && tuning_err.len == 0);
    }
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

let INPUT = tuning::Input {
    stick_deadzone:   0.2,
    trigger_deadzone: 0.1,
    steer_seconds:    0.5,
    centre_seconds:   0.25,
    half_lock_speed:  20.0,
};
let FRAME: f32 = 1.0 / 60.0;

// One frame of `r` from a centred keyboard steer, standing still.
fn once(r: bindings::Readings) -> command::Command {
    var held = bindings::KeySteer { value: 0.0 };
    return bindings::to_command(r, INPUT, held, 0.0, FRAME);
}

// The keyboard's steer after `frames` frames of `r` at `speed`, from `held`.
fn steer_after(r: bindings::Readings, held: bindings::KeySteer&, speed: f32, frames: i64) -> f32 {
    var last: f32 = 0.0;
    for _ in frames { last = bindings::to_command(r, INPUT, held, speed, FRAME).steer; }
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
    var held = bindings::KeySteer { value: 0.0 };
    let first = steer_after(right, held, 0.0, 1);
    harness::check("one frame of a steer key turns one frame's share of the lock", abs(first - FRAME / INPUT.steer_seconds) < TOLERANCE);
    let halfway = steer_after(right, held, 0.0, 14);
    harness::check("a quarter second of it turns half the lock", abs(halfway - 0.5) < TOLERANCE);
    harness::check("held long, standing still, it reaches the whole lock", steer_after(right, held, 0.0, 60) == 1.0);
    harness::check("let go, it is back at centre in the centring time",
                   abs(steer_after(bindings::Readings { .. }, held, 0.0, 15)) < TOLERANCE);

    var fast = bindings::KeySteer { value: 0.0 };
    harness::check("at the half-lock speed a held key reaches half the lock",
                   abs(steer_after(right, fast, INPUT.half_lock_speed, 120) - 0.5) < TOLERANCE);
    var across = bindings::KeySteer { value: 1.0 };
    let flicked = steer_after(bindings::Readings { left: true, .. }, across, 0.0, 1);
    harness::check("turning the other way it leaves the lock at the centring rate",
                   abs(flicked - (1.0 - FRAME / INPUT.centre_seconds)) < TOLERANCE);
}
