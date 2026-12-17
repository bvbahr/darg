// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The steering aid's law (DESIGN approach 7), tested on the bindings alone with the car's feedback made up: the
// window around the front axle's course, the lock, the speed the aid needs, the hold in the air, the neutral and the
// release, under each pipeline: (a) the keys assisted and the stick raw, (b) both assisted. What the law does to a
// car is G8's (g8_tests).

namespace aid_tests;

import bindings;
import car;
import command;
import course;
import host;
import math;
import rig;
import sim;
import tests.fixtures;
import tests.harness;
import tests.scenario;
import tuning;

let FRAME:          f32 = 1.0 / 60.0;
let TOLERANCE:      f32 = 0.0001;
let LOCK_DEGREES:   f32 = 28.0;
let WINDOW_DEGREES: f32 = 3.0;
let CRUISE:         f32 = 20.0;
// Long enough, in frames, for a steer to travel from one lock to the other at the tuning's rates and settle.
let SETTLE = 180;

fn run() {
    the_window_follows_the_course();
    the_window_is_cut_at_the_lock();
    the_aid_needs_speed_ground_and_a_request();
    the_air_holds_the_window();
    the_ground_is_remembered_through_the_air();
    a_reset_without_a_step_forgets_the_ground();
    release_and_neutral();
    the_steer_reaches_a_fixed_target_in_time();
    the_stick_alone();
    the_key_against_the_stick();
    a_reload_changes_the_setting_at_once();
    a_reload_changes_the_window_and_the_speed();
    a_reset_forgets_the_ground();
    the_window_is_the_tuning_s();
}

// `value` is within TOLERANCE of `expected`.
fn close(name: const u8[:], value: f32, expected: f32) {
    harness::within(name, value, expected - TOLERANCE, expected + TOLERANCE);
}

fn input(aid: tuning::SteeringAid) -> tuning::Input {
    return tuning::Input {
        stick_deadzone: 0.2, trigger_deadzone: 0.1, steer_seconds: 0.5, centre_seconds: 0.25, half_lock_speed: 20.0,
        steering_aid:   aid, aid_window: WINDOW_DEGREES, aid_speed: 3.0,
    };
}

fn radians(degrees: f32) -> f32 {
    return degrees * PI / 180.0;
}

// The car at `speed` m/s with its front axle's course `course` degrees to the left, as of the last time a front wheel
// was grounded; `grounded` says whether one has been since the last reset.
fn car(speed: f32, course: f32, grounded: bool) -> command::Feedback {
    return command::Feedback { speed: speed, ground_course: radians(course), ground_seen: grounded, lock: radians(LOCK_DEGREES) };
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
        let name:    u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        let courses: f32[5]  = [0.0, 5.0, -5.0, 12.0, -12.0];
        for course in courses {
            var right = bindings::centred();
            let by_right = steer_after(held(true, false, 0.0), aid, right, car(CRUISE, course, true), SETTLE);
            close(str("aid ", name, ": the right key at a course of ", course, " degrees settles at the window's edge"),
                          by_right, command_for(nearest_to_the_right(course)));
            var left = bindings::centred();
            let by_left = steer_after(held(false, true, 0.0), aid, left, car(CRUISE, course, true), SETTLE);
            close(str("aid ", name, ": the left key at a course of ", course, " degrees settles at the window's edge"),
                          by_left, command_for(nearest_to_the_left(course)));
        }
        var sliding = bindings::centred();
        let counter = steer_after(held(true, false, 0.0), aid, sliding, car(CRUISE, 12.0, true), SETTLE);
        harness::check(str("aid ", name, ": the right key against a slide to the left steers left, towards the path"), counter < 0.0);
        var mirror = bindings::centred();
        harness::check(str("aid ", name, ": and the left key against a slide to the right steers right"),
                       steer_after(held(false, true, 0.0), aid, mirror, car(CRUISE, -12.0, true), SETTLE) > 0.0);
        close(str("aid ", name, ": a request already inside the window is its own"),
                      bindings::window(0.04, 0.0, radians(WINDOW_DEGREES), radians(LOCK_DEGREES)), 0.04);
    }
}

// The window sits in the lock: a course beyond the lock leaves the wheels at it, either way, whatever the request.
fn the_window_is_cut_at_the_lock() {
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        var a = bindings::centred();
        close(str("aid ", name, ": a slide of 40 degrees left puts the right key at full left lock"),
                      steer_after(held(true, false, 0.0), aid, a, car(CRUISE, 40.0, true), SETTLE), -1.0);
        var b = bindings::centred();
        close(str("aid ", name, ": and the left key too"),
                      steer_after(held(false, true, 0.0), aid, b, car(CRUISE, 40.0, true), SETTLE), -1.0);
        var c = bindings::centred();
        close(str("aid ", name, ": a slide of 40 degrees right puts either key at full right lock"),
                      steer_after(held(false, true, 0.0), aid, c, car(CRUISE, -40.0, true), SETTLE), 1.0);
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
            close(str("aid ", name, ": at ", speed, " m/s the key is the aid-off key, ", share, " of the lock"),
                          steer_after(held(true, false, 0.0), aid, s, car(speed, 0.0, true), SETTLE), share);
        }
        var fast = bindings::centred();
        harness::check(str("aid ", name, ": just above the aid speed the aid is live"),
                       steer_after(held(true, false, 0.0), aid, fast, car(aid_speed + 0.01, 0.0, true), SETTLE) < 0.2);
        var airborne = bindings::centred();
        let before_ground = steer_after(held(true, false, 0.0), aid, airborne, car(CRUISE, 0.0, false), SETTLE);
        close(str("aid ", name, ": a car that has not yet had a front wheel down has no aid"),
                      before_ground, 1.0 / (1.0 + CRUISE / free.half_lock_speed));
    }
}

// The car's feedback carries the course last seen on the ground, so in the air the window stays on it, and below the
// aid speed the aid is off in the air as on the ground.
fn the_air_holds_the_window() {
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        var s = bindings::centred();
        close(str("aid ", name, ": the window stays on the course last seen on the ground"),
                      steer_after(held(true, false, 0.0), aid, s, car(CRUISE, 8.0, true), SETTLE), command_for(nearest_to_the_right(8.0)));
        var slow = bindings::centred();
        close(str("aid ", name, ": under the aid speed the aid is off in the air too"),
                      steer_after(held(true, false, 0.0), aid, slow, car(1.0, 8.0, true), SETTLE),
                      1.0 / (1.0 + 1.0 / input(aid).half_lock_speed));
    }
}

// The car holds the course of the last step a front wheel was grounded across the steps it spends in the air, which
// is what the window rests on there, and `place` clears it. A car lifted off the ground keeps its course; one placed
// anew in the air has none.
fn the_ground_is_remembered_through_the_air() {
    let r = fixtures::the_4x4();
    var s = scenario::rolling(r, scenario::the_games(), CRUISE);
    defer scenario::destroy(s);
    harness::check("air: a car not yet stepped has seen no ground", !car::feedback(s.car).ground_seen);
    for _ in 30 { scenario::step(s, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.3 }); }
    let down = car::feedback(s.car);
    harness::check("air: after steps on the ground it has seen ground", down.ground_seen);
    harness::check("air: and its course is the front axle's, turned left by a left steer", abs(down.ground_course) > 0.0001);
    scenario::lift(s, 5.0);
    for _ in 20 { scenario::step(s, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: -0.5 }); }
    harness::check("air: still in the air after the steps", car::feedback(s.car).ground_seen && scenario::sample(s).at.p.y > 2.0);
    let before = car::feedback(s.car).ground_course;
    for _ in 20 { scenario::step(s, car::Controls { throttle: 0.0, brake: 0.0, handbrake: 0.0, steer: 0.5 }); }
    close("air: the course stays what the last grounded step left, across any number of steps in the air",
          car::feedback(s.car).ground_course, before);
    car::place(s.car, float3 { 0.0, 5.0, 0.0 }, physics::quat_identity);
    harness::check("air: a placed car has no ground and no course", !car::feedback(s.car).ground_seen && car::feedback(s.car).ground_course == 0.0);
}

// A reset pressed in a frame that runs no step waits in the host for the next step, and until then the sim still
// holds the car from before it: the aid is given no ground and no course for it, for that frame and the ones that
// follow until a step takes the reset.
fn a_reset_without_a_step_forgets_the_ground() {
    let t = fixtures::read_tuning();
    var c = course::Course { .. };
    let err = fixtures::read_course(c);
    harness::check(str("reset: the fixture course loads: ", err), err.len == 0);
    var world = sim::create(t, c, fixtures::the_4x4(), fixtures::chassis_boxes(), course::start_named(c, t.vehicle.start));
    defer sim::destroy(world);
    var h = host::held();
    host::run(world, h, command::IDLE, 5);
    harness::check("reset: the sim has seen the ground", sim::feedback(world).ground_seen);
    harness::check("reset: and the host gives it as it is, nothing waiting", host::feedback(world, h).ground_seen);
    host::run(world, h, command::Command { reset: true, .. }, 0);
    harness::check("reset: a reset waiting for a step: the sim still has the old ground", sim::feedback(world).ground_seen);
    let waiting = host::feedback(world, h);
    harness::check("reset: but the host gives the aid none of it", !waiting.ground_seen && waiting.ground_course == 0.0);
    host::run(world, h, command::IDLE, 0);
    harness::check("reset: and still none a frame later, before any step", !host::feedback(world, h).ground_seen);
    host::run(world, h, command::IDLE, 1);
    harness::check("reset: once a step has taken the reset the car's own feedback is back", host::feedback(world, h).ground_seen);
}

// The deadline DESIGN gives for the held steer to reach a target that stays where it is, from `old`: the distance at
// the rate it goes at when the target is on the same side, and across centre the way in at the centring rate and the
// way out at the turning rate.
fn deadline(old: f32, target: f32, i: tuning::Input) -> f32 {
    let centre = 1.0 / i.centre_seconds;
    let turn = 1.0 / i.steer_seconds;
    guard old * target >= 0.0 else { return abs(old) / centre + abs(target) / turn; }
    return abs(target - old) / (if abs(target) < abs(old) { centre } else { turn });
}

// With the car's course and speed held fixed, and so the law's target, the held steer reaches it within the deadline
// plus one frame and stays: from either side of the target and across centre, under each pipeline.
fn the_steer_reaches_a_fixed_target_in_time() {
    let olds:    f32[5]  = [0.0, -0.8, 0.5, 0.5, -0.2];
    let courses: f32[5]  = [0.0, 12.0, 12.0, 0.0, -40.0];
    let rights:  bool[5] = [true, true, true, false, true];
    for aid in [tuning::SteeringAid.Keys, tuning::SteeringAid.Both] {
        let name: u8[>..] = if aid == tuning::SteeringAid.Keys { "(a)" } else { "(b)" };
        let i = input(aid);
        for k in olds.len {
            let target = if rights[k] { command_for(nearest_to_the_right(courses[k])) } else { command_for(nearest_to_the_left(courses[k])) };
            let label = str("aid ", name, ": from ", olds[k], " to ", target, " at a course of ", courses[k], " degrees");
            var s = bindings::centred();
            s.value = olds[k];
            let readings = held(rights[k], !rights[k], 0.0);
            let limit = deadline(olds[k], target, i) + FRAME;
            var reached = -1.0;
            var strayed = false;
            for f in 120 {
                bindings::to_command(readings, i, s, car(CRUISE, courses[k], true), FRAME);
                let there = abs(s.value - target) <= TOLERANCE * 0.01;
                if reached < 0.0 && there { reached = (f + 1) * FRAME; }
                if reached >= 0.0 && !there { strayed = true; }
            }
            harness::check(str(label, ": it is reached"), reached >= 0.0);
            harness::check(str(label, ": within the deadline of ", limit, " s, at ", reached), reached >= 0.0 && reached <= limit + 1.0e-4);
            harness::check(str(label, ": and it stays there"), !strayed);
        }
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
        close(str("aid ", name, ": released, one frame returns it at the centring rate"), one, from - sign(from) * FRAME / 0.25);
        close(str("aid ", name, ": and within the centring time it is at centre"),
                      steer_after(held(false, false, 0.0), aid, s, car(CRUISE, 15.0, true), 15), 0.0);
        var turn = bindings::centred();
        close(str("aid ", name, ": a key held from centre turns at the turning rate, one frame"),
                      steer_after(held(true, false, 0.0), aid, turn, car(CRUISE, 0.0, true), 1),
                      steer_step_to(command_for(nearest_to_the_right(0.0))));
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
    close("aid (a): the stick at full right is raw on the first frame, at speed",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Keys, raw, car(CRUISE, 0.0, true), 1), 1.0);
    var slide = bindings::centred();
    close("aid (a): and in a slide, beyond the window",
                  steer_after(held(false, false, -1.0), tuning::SteeringAid.Keys, slide, car(CRUISE, 15.0, true), 1), -1.0);
    var half = bindings::centred();
    close("aid (a): a half stick is its rescaled self, not windowed",
                  steer_after(held(false, false, 0.6), tuning::SteeringAid.Keys, half, car(CRUISE, 0.0, true), SETTLE), 0.5);

    var windowed = bindings::centred();
    let first = steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, windowed, car(CRUISE, 0.0, true), 1);
    close("aid (b): the stick at full right is smoothed, one frame at the turning rate", first, FRAME / 0.5);
    close("aid (b): and settles at the window's edge",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, windowed, car(CRUISE, 0.0, true), SETTLE),
                  command_for(nearest_to_the_right(0.0)));
    var counter = bindings::centred();
    close("aid (b): the stick against a slide to the left steers to the window's edge across it",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, counter, car(CRUISE, 12.0, true), SETTLE),
                  command_for(nearest_to_the_right(12.0)));
    var slow = bindings::centred();
    close("aid (b): under the aid speed the stick is the unaided sum, smoothed",
                  steer_after(held(false, false, 1.0), tuning::SteeringAid.Both, slow, car(1.0, 0.0, true), SETTLE), 1.0);
}

// The right key against the stick at full left: (a) the sum of the assisted key and the raw stick; (b) their sum is
// nothing asked, so the steer goes to centre at the centring rate and stays.
fn the_key_against_the_stick() {
    var a = bindings::centred();
    close("aid (a): the right key against the full left stick is the assisted key and the raw stick, summed",
                  steer_after(held(true, false, -1.0), tuning::SteeringAid.Keys, a, car(CRUISE, 0.0, true), SETTLE),
                  command_for(nearest_to_the_right(0.0)) - 1.0);
    var b = bindings::centred();
    b.value = 0.5;
    let one = bindings::to_command(held(true, false, -1.0), input(tuning::SteeringAid.Both), b, car(CRUISE, 0.0, true), FRAME).steer;
    close("aid (b): the same readings ask nothing, so one frame centres at the centring rate", one, 0.5 - FRAME / 0.25);
    close("aid (b): and it reaches centre and stays",
                  steer_after(held(true, false, -1.0), tuning::SteeringAid.Both, b, car(CRUISE, 0.0, true), SETTLE), 0.0);
    var off = bindings::centred();
    close("aid off: the right key against the full left stick is the half-lock key less the stick",
                  steer_after(held(true, false, -1.0), tuning::SteeringAid.Off, off, car(CRUISE, 0.0, true), SETTLE),
                  1.0 / (1.0 + CRUISE / 20.0) - 1.0);
}

// A reload swaps the tuning under a running drive: the next frame takes the new setting, the car's feedback carrying
// the ground it has seen; a restarted drive starts centred.
fn a_reload_changes_the_setting_at_once() {
    var s = bindings::centred();
    let unaided = steer_after(held(true, false, 0.0), tuning::SteeringAid.Off, s, car(CRUISE, 10.0, true), SETTLE);
    close("reload: with the aid off a held key is the half-lock key", unaided, 0.5);
    let aided = steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, s, car(CRUISE, 10.0, true), SETTLE);
    close("reload: switched to the keys' aid, the next frames are the window's, on the course the car holds",
                  aided, command_for(nearest_to_the_right(10.0)));
    close("reload: and back, the half-lock key again", steer_after(held(true, false, 0.0), tuning::SteeringAid.Off, s, car(CRUISE, 10.0, true), SETTLE), 0.5);
    harness::check("reload: a restarted drive starts centred", bindings::centred().value == 0.0);
}

// The window and the aid speed are read from the tuning each frame, so a reload that changes either takes at once:
// a narrower window settles at its own edge, a faster aid speed than the car's turns the aid off, and both back.
fn a_reload_changes_the_window_and_the_speed() {
    var s = bindings::centred();
    let wide = input(tuning::SteeringAid.Keys);
    var narrow = wide;
    narrow.aid_window = 1.0;
    var fast = wide;
    fast.aid_speed = CRUISE + 5.0;
    let readings = held(true, false, 0.0);
    for _ in SETTLE { bindings::to_command(readings, wide, s, car(CRUISE, 0.0, true), FRAME); }
    close("reload: the window as it was", s.value, command_for(-WINDOW_DEGREES));
    for _ in SETTLE { bindings::to_command(readings, narrow, s, car(CRUISE, 0.0, true), FRAME); }
    close("reload: reloaded to 1 degree, the key settles at the new edge", s.value, command_for(-1.0));
    for _ in SETTLE { bindings::to_command(readings, wide, s, car(CRUISE, 0.0, true), FRAME); }
    close("reload: and back to 3 degrees", s.value, command_for(-WINDOW_DEGREES));
    for _ in SETTLE { bindings::to_command(readings, fast, s, car(CRUISE, 0.0, true), FRAME); }
    close("reload: an aid speed above the car's turns the aid off, the key is the half-lock key", s.value, 1.0 / (1.0 + CRUISE / wide.half_lock_speed));
    for _ in SETTLE { bindings::to_command(readings, wide, s, car(CRUISE, 0.0, true), FRAME); }
    close("reload: and back, the aid is live again", s.value, command_for(-WINDOW_DEGREES));
}

// A reset gives the aid no ground: the frame it is pressed in has none whatever the feedback says, so the key is the
// one without the aid there, and the next frames, with the car's own feedback, bring it back.
fn a_reset_forgets_the_ground() {
    let pressed = bindings::Readings { right: true, reset: true, .. };
    var s = bindings::centred();
    steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, s, car(CRUISE, 10.0, true), SETTLE);
    let windowed = s.value;
    let cmd = bindings::to_command(pressed, input(tuning::SteeringAid.Keys), s, car(CRUISE, 10.0, true), FRAME);
    harness::check("reset: the reset frame carries the reset on", cmd.reset);
    var a = bindings::centred();
    steer_after(held(true, false, 0.0), tuning::SteeringAid.Keys, a, car(CRUISE, 10.0, true), SETTLE);
    var b = bindings::centred();
    b.value = a.value;
    var c = bindings::centred();
    c.value = a.value;
    let with_ground = bindings::to_command(held(true, false, 0.0), input(tuning::SteeringAid.Keys), b, car(CRUISE, 10.0, true), FRAME).steer;
    let without = bindings::to_command(pressed, input(tuning::SteeringAid.Keys), c, car(CRUISE, 10.0, true), FRAME).steer;
    close("reset: the window's steer is held on a frame with ground", with_ground, windowed);
    harness::check("reset: but the reset frame goes towards the key's own share of the lock, not the window's", without > windowed);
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
        close(str("window: a ", width, " degree window settles a right key at ", width, " degrees of lock"),
                      last, command_for(-width));
    }
}
