// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a command. Keyboard and gamepad differ only here, in what they
// say; the simulation cannot tell them apart. Pure, so it is tested without a window.
//
// A key is all or nothing, where a stick is held anywhere between, so a key's steer is helped: it turns
// towards the lock at a rate and returns to centre at another, and the faster the car the less of the
// lock it reaches, as a driver's hands would. The stick is the driver's own and is passed as it is.
//
// The steering aid goes further, for the settings that name it (tuning::SteeringAid): it steers to where the front
// tyres grip, within a window of the angle the front axle is travelling at, so a held key neither scrubs the tyres
// at a lock the speed cannot use nor leaves a slide uncaught. It is the input side's, as D-F3G7J4PTL2L7V7IN has it:
// it reads what the simulation published (command::Feedback) and gives its steer as the command's.

namespace bindings;

import command;
import math;
import tuning;

// What the devices held at one frame. Triggers run 0 to 1, the stick -1 to 1, both undeadened; a
// gamepad that is not connected reads as all zeros. `reset` is this frame's press only.
struct Readings {
    forward:    bool,
    back:       bool,
    left:       bool,
    right:      bool,
    handbrake:  bool,
    reset:      bool,
    stick_x:    f32,
    accelerate: f32,
    brake:      f32,
}

// What the steering has reached and remembers, carried from frame to frame. `value` is the held steer, -1 to 1,
// to the right positive: the keys' alone, or with the aid on both devices, the keys' and the stick's. `course` is the
// front axle's course, left positive in radians, when a front wheel was last grounded, which `seen` says has happened
// since the last reset.
struct Steer { value: f32, course: f32, seen: bool }

// The steering of a car that has not moved: centred, and having seen no ground.
fn centred() -> Steer {
    return Steer { value: 0.0, course: 0.0, seen: false };
}

// The command for this frame's readings `r`, `seconds` long, with the car as `car` says it is; moves the steering
// `held` on.
fn to_command(r: Readings, input: tuning::Input, held: Steer&, car: command::Feedback, seconds: f32) -> command::Command {
    let keys = key_axis(r.right, r.left);
    let stick = deadzone(r.stick_x, input.stick_deadzone);
    remember(held, car, r.reset);
    // With the aid on both devices the two are summed before anything else and steered as one; otherwise the keys
    // are steered alone and the stick is added to them, as it is.
    let both = input.steering_aid == tuning::SteeringAid.Both;
    let asked = if both { clamp(keys + stick, -1.0, 1.0) } else { keys };
    let free = if both { clamp(keys * lock_share(input, car.speed) + stick, -1.0, 1.0) } else { keys * lock_share(input, car.speed) };
    held.value = key_steer(held.value, steer_target(asked, free, input, held, car), input, seconds);
    return command::Command {
        throttle:  clamp(key_value(r.forward) + deadzone(r.accelerate, input.trigger_deadzone), 0.0, 1.0),
        brake:     clamp(key_value(r.back) + deadzone(r.brake, input.trigger_deadzone), 0.0, 1.0),
        handbrake: key_value(r.handbrake),
        steer:     if both { held.value } else { clamp(held.value + stick, -1.0, 1.0) },
        reset:     r.reset,
    };
}

// Notes the front axle's course while a front wheel is on the ground, and forgets it on a reset, whose frame's
// feedback is the car's from before it.
fn remember(held: Steer&, car: command::Feedback, reset: bool) {
    if reset {
        held.course = 0.0;
        held.seen = false;
    } else if car.front_grounded {
        held.course = car.front_course;
        held.seen = true;
    }
}

// Where the steer is going, given what is `asked` of it (-1 to 1, 0 for nothing) and what it falls back to without
// the aid, `free`: nothing asked is centre, at any speed; else the window's target while the aid is live; else
// `free`. Live is: the setting on, the car faster forward than the tuning's aid speed (so reversing never brings it
// in), and a front wheel grounded now or since the last reset. In the air it is the course last seen on the ground
// the window stays on.
fn steer_target(asked: f32, free: f32, input: tuning::Input, held: Steer, car: command::Feedback) -> f32 {
    guard asked != 0.0 else { return 0.0; }
    let live = input.steering_aid != tuning::SteeringAid.Off && car.speed > input.aid_speed && held.seen && car.lock > 0.0;
    guard live else { return free; }
    return window(asked, held.course, input.aid_window * PI / 180.0, car.lock);
}

// The steer, as a command, that a request `asked` (-1 to 1, right positive) becomes within `width` radians either
// side of the front axle's `course`: the request is the angle it would turn the centreline wheel to (the rig scales
// the tangent of the angle by the command), that angle is held to the window around the course and to the lock, and
// the result is the command that turns the wheel to it. Left positive for the angles and right for the commands,
// hence the signs.
fn window(asked: f32, course: f32, width: f32, lock: f32) -> f32 {
    let requested = -atan(asked * tan(lock));
    let target = clamp(clamp(requested, course - width, course + width), -lock, lock);
    return -tan(target) / tan(lock);
}

// The steer a frame of `seconds` on from `now`, going to `target`: at the centring rate where that is nearer centre
// or across it, else at the turning rate, never past where it is going.
fn key_steer(now: f32, target: f32, input: tuning::Input, seconds: f32) -> f32 {
    let returning = abs(target) < abs(now) || target * now < 0.0;
    let rate = 1.0 / (if returning { input.centre_seconds } else { input.steer_seconds });
    let reach = rate * seconds;
    return now + clamp(target - now, -reach, reach);
}

// The share of the lock a held key reaches at `speed`: all of it standing still, half at the tuning's
// half-lock speed, and less beyond.
fn lock_share(input: tuning::Input, speed: f32) -> f32 {
    return 1.0 / (1.0 + abs(speed) / input.half_lock_speed);
}

fn key_value(down: bool) -> f32 {
    return if down { 1.0 } else { 0.0 };
}

fn key_axis(positive: bool, negative: bool) -> f32 {
    return key_value(positive) - key_value(negative);
}

// Zero inside the deadzone, then rescaled so the axis still reaches 1 at full deflection.
fn deadzone(value: f32, zone: f32) -> f32 {
    let size = abs(value);
    guard size > zone else { return 0.0; }
    return sign(value) * (size - zone) / (1.0 - zone);
}
