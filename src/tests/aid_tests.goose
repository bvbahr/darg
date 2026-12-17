// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The steering aid's law (DESIGN approach 7), tested on the bindings alone with the car's feedback made up: the
// window around the front axle's course, the lock, the speed the aid needs, the hold in the air, the neutral and the
// release, under each pipeline: (a) the keys assisted and the stick raw, (b) both assisted. What the law does to a
// car is G8's (g8_tests).

namespace aid_tests;

import bindings;
import command;
import math;
import tests.harness;
import tuning;

let FRAME: f32 = 1.0 / 60.0;
let TOLERANCE: f32 = 0.0001;
let LOCK_DEGREES: f32 = 28.0;
let WINDOW_DEGREES: f32 = 3.0;
let CRUISE: f32 = 20.0;
// Long enough, in frames, for a steer to travel from one lock to the other at the tuning's rates and settle.
let SETTLE = 180;

fn run() {
    the_window_follows_the_course();
    the_window_is_cut_at_the_lock();
    the_aid_needs_speed_ground_and_a_request();
    the_air_holds_the_window();
    release_and_neutral();
    the_stick_alone();
    the_key_against_the_stick();
    a_reload_changes_the_setting_at_once();
    a_reset_forgets_the_ground();
    the_window_is_the_tuning_s();
}

fn input(aid: tuning::SteeringAid) -> tuning::Input {
    return tuning::Input {
        stick_deadzone: 0.2, trigger_deadzone: 0.1, steer_seconds: 0.5, centre_seconds: 0.25, half_lock_speed: 20.0,
        steering_aid: aid, aid_window: WINDOW_DEGREES, aid_speed: 3.0,
    };
}

fn radians(degrees: f32) -> f32 {
    return degrees * PI / 180.0;
}

// The car at `speed` m/s with its front axle's course `course` degrees to the left, on the ground or in the air.
fn car(speed: f32, course: f32, grounded: bool) -> command::Feedback {
    return command::Feedback { speed: speed, front_course: radians(course), front_grounded: grounded, lock: radians(LOCK_DEGREES) };
}

fn held(right: bool, left: bool, stick: f32) -> bindings::Readings {
    return bindings::Readings { right: right, left: left, stick_x: stick, .. };
}

// The steer after `frames` frames of `r` under `aid`, the car `feedback`, from `steering`.
fn steer_after(r: bindings::Readings, aid: tuning::SteeringAid, steering: bindings::Steer&, feedback: command::Feedback, frames: i64) -> f32 {
    var last: f32 = 0.0;
    for _ in frames { last = bindings::to_command(r, input(aid), steering, feedback, FRAME).steer; }
    return last;
}

// The command the centreline wheel's angle `target` degrees to the left (the rig scales its tangent by the command,
// the command being to the right) comes from, worked in degrees and apart from the bindings' own.
fn command_for(target: f32) -> f32 {
    return -tan(radians(target)) / tan(radians(LOCK_DEGREES));
}

// What the aid steers a full request to the right to, given the course `course` degrees to the left, in degrees to
// the left: the window's edge nearest the request, the lock's if that is nearer.
fn nearest_to_the_right(course: f32) -> f32 {
    return max(course - WINDOW_DEGREES, -LOCK_DEGREES);
}

fn nearest_to_the_left(course: f32) -> f32 {
    return min(course + WINDOW_DEGREES, LOCK_DEGREES);
}

// The window, turning right and left, with a front axle already sliding either way: the steer settles at the
// window's edge nearest the request, which across the course is counter-steering, and is the mirror of itself.
fn the_window_follows_the_course() {
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        let courses: f32[5] = [0.0, 5.0, -5.0, 12.0, -12.0];
        for course in courses {
            var right = bindings::centred();
            let by_right = steer_after(held(true, false, 0.0), aid, right, car(CRUISE, course, true), SETTLE);
            harness::near(str("aid ", name, ": the right key at a course of ", course, " degrees settles at the window's edge"),
                          by_right, command_for(nearest_to_the_right(course)), TOLERANCE);
            var left = bindings::centred();
            let by_left = steer_after(held(false, true, 0.0), aid, left, car(CRUISE, course, true), SETTLE);
            harness::near(str("aid ", name, ": the left key at a course of ", course, " degrees settles at the window's edge"),
                          by_left, command_for(nearest_to_the_left(course)), TOLERANCE);
        }
        var sliding = bindings::centred();
        let counter = steer_after(held(true, false, 0.0), aid, sliding, car(CRUISE, 12.0, true), SETTLE);
        harness::check(str("aid ", name, ": the right key against a slide to the left steers left, towards the path"), counter < 0.0);
        var mirror = bindings::centred();
        harness::check(str("aid ", name, ": and the left key against a slide to the right steers right"),
                       steer_after(held(false, true, 0.0), aid, mirror, car(CRUISE, -12.0, true), SETTLE) > 0.0);
        harness::near(str("aid ", name, ": a request already inside the window is its own"),
                      bindings::window(0.04, 0.0, radians(WINDOW_DEGREES), radians(LOCK_DEGREES)), 0.04, TOLERANCE);
    }
}

// The window sits in the lock: a course beyond the lock leaves the wheels at it, either way, whatever the request.
fn the_window_is_cut_at_the_lock() {
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        var a = bindings::centred();
        harness::near(str("aid ", name, ": a slide of 40 degrees left puts the right key at full left lock"),
                      steer_after(held(true, false, 0.0), aid, a, car(CRUISE, 40.0, true), SETTLE), -1.0, TOLERANCE);
        var b = bindings::centred();
        harness::near(str("aid ", name, ": and the left key too"),
                      steer_after(held(false, true, 0.0), aid, b, car(CRUISE, 40.0, true), SETTLE), -1.0, TOLERANCE);
        var c = bindings::centred();
        harness::near(str("aid ", name, ": a slide of 40 degrees right puts either key at full right lock"),
                      steer_after(held(false, true, 0.0), aid, c, car(CRUISE, -40.0, true), SETTLE), 1.0, TOLERANCE);
        var d = bindings::centred();
        harness::check(str("aid ", name, ": the steer never leaves the command's range"),
                       abs(steer_after(held(true, false, 1.0), aid, d, car(CRUISE, -80.0, true), SETTLE)) <= 1.0);
    }
}

// No aid without a request, below the aid speed (a car reversing has none), or before a front wheel has touched the
// ground: then the key is what it is without the aid, its share of the lock at that speed.
fn the_aid_needs_speed_ground_and_a_request() {
    let aid_speed = input(tuning::SteeringAid.Keys).aid_speed;
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        let free = input(aid);
        let speeds: f32[5] = [0.0, 1.5, aid_speed, -CRUISE, -aid_speed - 1.0];
        for speed in speeds {
            var s = bindings::centred();
            let share = 1.0 / (1.0 + abs(speed) / free.half_lock_speed);
            harness::near(str("aid ", name, ": at ", speed, " m/s the key is the aid-off key, ", share, " of the lock"),
                          steer_after(held(true, false, 0.0), aid, s, car(speed, 0.0, true), SETTLE), share, TOLERANCE);
        }
        var fast = bindings::centred();
        harness::check(str("aid ", name, ": just above the aid speed the aid is live"),
                       steer_after(held(true, false, 0.0), aid, fast, car(aid_speed + 0.01, 0.0, true), SETTLE) < 0.2);
        var airborne = bindings::centred();
        let before_ground = steer_after(held(true, false, 0.0), aid, airborne, car(CRUISE, 0.0, false), SETTLE);
        harness::near(str("aid ", name, ": a car that has not yet had a front wheel down has no aid"),
                      before_ground, 1.0 / (1.0 + CRUISE / free.half_lock_speed), TOLERANCE);
    }
}

// In the air the window stays on the course last seen on the ground, whatever the car then says; the first grounded
// step's course takes it again.
fn the_air_holds_the_window() {
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        var s = bindings::centred();
        let down = steer_after(held(true, false, 0.0), aid, s, car(CRUISE, 8.0, true), SETTLE);
        harness::near(str("aid ", name, ": on the ground the window is on the course"), down, command_for(nearest_to_the_right(8.0)), TOLERANCE);
        let up = steer_after(held(true, false, 0.0), aid, s, car(CRUISE, -9.0, false), SETTLE);
        harness::near(str("aid ", name, ": in the air it stays on the last grounded course, not the one the air says"),
                      up, command_for(nearest_to_the_right(8.0)), TOLERANCE);
        let landed = steer_after(held(true, false, 0.0), aid, s, car(CRUISE, -9.0, true), SETTLE);
        harness::near(str("aid ", name, ": landed, the first grounded course takes it again"), landed, command_for(nearest_to_the_right(-9.0)), TOLERANCE);
        var slow = bindings::centred();
        steer_after(held(true, false, 0.0), aid, slow, car(CRUISE, 8.0, true), 1);
        harness::near(str("aid ", name, ": under the aid speed the aid is off in the air too"),
                      steer_after(held(true, false, 0.0), aid, slow, car(1.0, 8.0, false), SETTLE),
                      1.0 / (1.0 + 1.0 / input(aid).half_lock_speed), TOLERANCE);
    }
}

// Nothing asked is centre at the centring rate whatever the speed, the course or the ground, and the key's return and
// turn rates are today's, at the key's own steer time.
fn release_and_neutral() {
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        var s = bindings::centred();
        steer_after(held(true, false, 0.0), aid, s, car(CRUISE, 15.0, true), SETTLE);
        let from = s.value;
        harness::check(str("aid ", name, ": held at a slide, the steer has left centre"), abs(from) > 0.2);
        let one = bindings::to_command(held(false, false, 0.0), input(aid), s, car(CRUISE, 15.0, true), FRAME).steer;
        harness::near(str("aid ", name, ": released, one frame returns it at the centring rate"), one, from - sign(from) * FRAME / 0.25, TOLERANCE);
        harness::near(str("aid ", name, ": and within the centring time it is at centre"),
                      steer_after(held(false, false, 0.0), aid, s, car(CRUISE, 15.0, true), 15), 0.0, TOLERANCE);
        var turn = bindings::centred();
        harness::near(str("aid ", name, ": a key held from centre turns at the turning rate, one frame"),
                      steer_after(held(true, false, 0.0), aid, turn, car(CRUISE, 0.0, true), 1),
                      steer_step_to(command_for(nearest_to_the_right(0.0))), TOLERANCE);
    }
}

// One frame's step from centre towards `target` at the turning rate.
fn steer_step_to(target: f32) -> f32 {
    return clamp(target, -FRAME / 0.5, FRAME / 0.5);
}

// A stick alone: raw under (a), at the stick's value on the first frame, at speed and at any course; under (b) taken
// into the window and smoothed, as the keys are.
fn the_stick_alone() {
    var raw = bindings::centred();
    harness::near("aid (a): the stick at full right is raw on the first frame, at speed",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Keys, raw, car(CRUISE, 0.0, true), 1), 1.0, TOLERANCE);
    var slide = bindings::centred();
    harness::near("aid (a): and in a slide, beyond the window",
                  steer_after(held(false, false, -1.0), tuning::SteeringAid.Keys, slide, car(CRUISE, 15.0, true), 1), -1.0, TOLERANCE);
    var half = bindings::centred();
    harness::near("aid (a): a half stick is its rescaled self, not windowed",
                  steer_after(held(false, false, 0.6), tuning::SteeringAid.Keys, half, car(CRUISE, 0.0, true), SETTLE), 0.5, TOLERANCE);

    var windowed = bindings::centred();
    let first = steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, windowed, car(CRUISE, 0.0, true), 1);
    harness::near("aid (b): the stick at full right is smoothed, one frame at the turning rate", first, FRAME / 0.5, TOLERANCE);
    harness::near("aid (b): and settles at the window's edge",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, windowed, car(CRUISE, 0.0, true), SETTLE),
                  command_for(nearest_to_the_right(0.0)), TOLERANCE);
    var counter = bindings::centred();
    harness::near("aid (b): the stick against a slide to the left steers to the window's edge across it",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, counter, car(CRUISE, 12.0, true), SETTLE),
                  command_for(nearest_to_the_right(12.0)), TOLERANCE);
    var slow = bindings::centred();
    harness::near("aid (b): under the aid speed the stick is the unaided sum, smoothed",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, slow, car(1.0, 0.0, true), SETTLE), 1.0, TOLERANCE);
}

// The right key against the stick at full left: (a) the sum of the assisted key and the raw stick; (b) their sum is
// nothing asked, so the steer goes to centre at the centring rate and stays.
fn the_key_against_the_stick() {
    var a = bindings::centred();
    harness::near("aid (a): the right key against the full left stick is the assisted key and the raw stick, summed",
                  steer_after(held(true, false, -1.0), tuning::SteeringAid.Keys, a, car(CRUISE, 0.0, true), SETTLE),
                  command_for(nearest_to_the_right(0.0)) - 1.0, TOLERANCE);
    var b = bindings::centred();
    b.value = 0.5;
    let one = bindings::to_command(held(true, false, -1.0), input(tuning::SteeringAid.Both), b, car(CRUISE, 0.0, true), FRAME).steer;
    harness::near("aid (b): the same readings ask nothing, so one frame centres at the centring rate", one, 0.5 - FRAME / 0.25, TOLERANCE);
    harness::near("aid (b): and it reaches centre and stays",
                  steer_after(held(true, false, -1.0), tuning::SteeringAid.Both, b, car(CRUISE, 0.0, true), SETTLE), 0.0, TOLERANCE);
    var off = bindings::centred();
    harness::near("aid off: the right key against the full left stick is the half-lock key less the stick",
                  steer_after(held(true, false, -1.0), tuning::SteeringAid.Off, off, car(CRUISE, 0.0, true), SETTLE),
                  1.0 / (1.0 + CRUISE / 20.0) - 1.0, TOLERANCE);
}

// A reload swaps the tuning under a running drive: the next frame takes the new setting, with what the steering has
// already seen of the ground; a restarted drive starts centred and unseen.
fn a_reload_changes_the_setting_at_once() {
    var s = bindings::centred();
    let unaided = steer_after(held(true, false, 0.0), tuning::SteeringAid.Off, s, car(CRUISE, 10.0, true), SETTLE);
    harness::near("reload: with the aid off a held key is the half-lock key", unaided, 0.5, TOLERANCE);
    let aided = steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, s, car(CRUISE, 10.0, true), SETTLE);
    harness::near("reload: switched to the keys' aid, the next frames are the window's, on the course seen while it was off",
                  aided, command_for(nearest_to_the_right(10.0)), TOLERANCE);
    harness::near("reload: and back, the half-lock key again", steer_after(held(true, false, 0.0), tuning::SteeringAid.Off, s, car(CRUISE, 10.0, true), SETTLE), 0.5, TOLERANCE);
    let fresh = bindings::centred();
    harness::check("reload: a restarted drive starts centred, with no ground seen", fresh.value == 0.0 && fresh.course == 0.0 && !fresh.seen);
}

// A reset forgets the ground and the course: the frame it is pressed in has no aid, whatever the car's feedback from
// before it said, and a front wheel down afterwards brings it back.
fn a_reset_forgets_the_ground() {
    var s = bindings::centred();
    steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, s, car(CRUISE, 10.0, true), 1);
    harness::check("reset: a grounded frame has seen ground and the course", s.seen && abs(s.course - radians(10.0)) < TOLERANCE);
    let pressed = bindings::Readings { right: true, reset: true, .. };
    let cmd = bindings::to_command(pressed, input(tuning::SteeringAid.Keys), s, car(CRUISE, 10.0, true), FRAME);
    harness::check("reset: the reset frame forgets both", !s.seen && s.course == 0.0 && cmd.reset);
    var again = bindings::centred();
    steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, again, car(CRUISE, 10.0, true), 1);
    bindings::to_command(pressed, input(tuning::SteeringAid.Keys), again, car(CRUISE, 10.0, true), FRAME);
    let in_the_air = steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, again, car(CRUISE, 10.0, false), SETTLE);
    harness::near("reset: in the air after it, no aid", in_the_air, 1.0 / (1.0 + CRUISE / 20.0), TOLERANCE);
    let down = steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, again, car(CRUISE, 10.0, true), SETTLE);
    harness::near("reset: and the ground seen again brings it back", down, command_for(nearest_to_the_right(10.0)), TOLERANCE);
}

// The window is the tuning's own `aid_window`, in degrees: 1, 3 and 6 degrees each settle at their own edge.
fn the_window_is_the_tuning_s() {
    let widths: f32[3] = [1.0, 3.0, 6.0];
    for width in widths {
        var tuned = input(tuning::SteeringAid.Keys);
        tuned.aid_window = width;
        var s = bindings::centred();
        var last: f32 = 0.0;
        for _ in SETTLE { last = bindings::to_command(held(true, false, 0.0), tuned, s, car(CRUISE, 0.0, true), FRAME).steer; }
        harness::near(str("window: a ", width, " degree window settles a right key at ", width, " degrees of lock"),
                      last, command_for(-width), TOLERANCE);
    }
}
