// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a command. Keyboard and gamepad differ only here, in what they
// say; the simulation cannot tell them apart. Pure, so it is tested without a window.
//
// A key is all or nothing, where a stick is held anywhere between, so a key's steer is helped: it turns
// towards the lock at a rate and returns to centre at another, and the faster the car the less of the
// lock it reaches, as a driver's hands would. The stick is the driver's own and is passed as it is.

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

// What the keyboard's steer has reached, carried from frame to frame: -1 to 1, to the right positive.
struct KeySteer { value: f32 }

// The command for this frame's readings `r`, `seconds` long, with the car going at `speed` m/s; moves
// the keyboard's steer `held` on.
fn to_command(r: Readings, input: tuning::Input, held: KeySteer&, speed: f32, seconds: f32) -> command::Command {
    held.value = key_steer(held.value, key_axis(r.right, r.left), input, speed, seconds);
    return command::Command {
        throttle:  clamp(key_value(r.forward) + deadzone(r.accelerate, input.trigger_deadzone), 0.0, 1.0),
        brake:     clamp(key_value(r.back) + deadzone(r.brake, input.trigger_deadzone), 0.0, 1.0),
        handbrake: key_value(r.handbrake),
        steer:     clamp(held.value + deadzone(r.stick_x, input.stick_deadzone), -1.0, 1.0),
        reset:     r.reset,
    };
}

// The keyboard's steer a frame of `seconds` on from `now`, the keys asking for `asked` (-1, 0 or 1)
// at `speed`: towards the lock the speed allows at the turning rate, and back towards centre at the
// centring rate, never past where it is going.
fn key_steer(now: f32, asked: f32, input: tuning::Input, speed: f32, seconds: f32) -> f32 {
    let target = asked * lock_share(input, speed);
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
