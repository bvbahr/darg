// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a command. Keyboard and gamepad differ only here, in what they
// say; the simulation cannot tell them apart. Pure, so it is tested without a window.

namespace bindings;

import command;
import math;
import tuning;

// What the devices held at one frame. Triggers run 0 to 1, the stick -1 to 1, both undeadened.
struct Readings {
    forward:    bool,
    back:       bool,
    left:       bool,
    right:      bool,
    stick_x:    f32,
    accelerate: f32,
    brake:      f32,
}

fn to_command(r: Readings, input: tuning::Input) -> command::Command {
    let keys_throttle = key_axis(r.forward, r.back);
    let keys_steer = key_axis(r.right, r.left);
    return command::Command {
        throttle: clamp(keys_throttle + r.accelerate - r.brake, -1.0, 1.0),
        steer:    clamp(keys_steer + deadzone(r.stick_x, input.stick_deadzone), -1.0, 1.0),
    };
}

fn key_axis(positive: bool, negative: bool) -> f32 {
    return (if positive { 1.0 } else { 0.0 }) - (if negative { 1.0 } else { 0.0 });
}

// Zero inside the deadzone, then rescaled so the axis still reaches 1 at full deflection.
fn deadzone(value: f32, zone: f32) -> f32 {
    let size = abs(value);
    guard size > zone else { return 0.0; }
    return sign(value) * (size - zone) / (1.0 - zone);
}
