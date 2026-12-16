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

fn bindings_merge_devices() {
    let input = tuning::Input { stick_deadzone: 0.2 };
    let idle = bindings::Readings { forward: false, back: false, left: false, right: false,
                                    stick_x: 0.0, accelerate: 0.0, brake: 0.0 };

    let keys = bindings::to_command(bindings::Readings { forward: true, right: true, .. }, input);
    harness::check("forward and right keys are full throttle and steer",
                   keys.throttle == 1.0 && keys.steer == 1.0);

    let gamepad = bindings::to_command(bindings::Readings { stick_x: 1.0, accelerate: 1.0, .. }, input);
    harness::check("a full stick and trigger give the same command as the keys",
                   gamepad.throttle == keys.throttle && gamepad.steer == keys.steer);

    let drift = bindings::to_command(bindings::Readings { stick_x: 0.15, .. }, input);
    harness::check("a stick inside the deadzone steers nothing", drift.steer == 0.0);

    let halfway = bindings::to_command(bindings::Readings { stick_x: 0.6, .. }, input);
    harness::check("outside the deadzone the stick rescales from zero", abs(halfway.steer - 0.5) < TOLERANCE);

    let both = bindings::to_command(bindings::Readings { forward: true, right: true, stick_x: 1.0, accelerate: 1.0, .. },
                                    input);
    harness::check("keys and gamepad pushing the same way stay within the command's range",
                   both.throttle == 1.0 && both.steer == 1.0);
    let both_back = bindings::to_command(bindings::Readings { back: true, left: true, stick_x: -1.0, brake: 1.0, .. },
                                         input);
    harness::check("and so they do pushing back and left", both_back.throttle == -1.0 && both_back.steer == -1.0);

    let brake = bindings::to_command(bindings::Readings { brake: 1.0, .. }, input);
    harness::check("the brake trigger reverses", brake.throttle == -1.0);
    harness::check("no input is the idle command", bindings::to_command(idle, input).throttle == command::IDLE.throttle);
}
