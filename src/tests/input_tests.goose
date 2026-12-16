// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The frame clock's stepper and the device bindings: the two ways into the simulation, and the
// reason it never has to look at either.

namespace input_tests;

import bindings;
import command;
import math;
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
