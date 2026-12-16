// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a command to the chase camera while driving: the mouse and the
// gamepad's right stick turn it round the vehicle and zoom it. Pure, so it is tested without a window.

namespace chase_bindings;

import bindings;
import camera;

// What the devices held at one frame, as they report it. `recentre` is this frame's press only.
struct Readings {
    drag:     float2,  // pixels the mouse moved with its button held, +x right, +y down
    wheel:    f32,     // steps the mouse wheel turned, away from the viewer positive
    stick:    float2,  // the right stick, +x right, +y down, undeadened
    recentre: bool,
}

// The command for this frame's readings `r`, `seconds` long. A drag to the right turns the vehicle to the
// right on the screen, as the showroom's orbit does, taking the camera round to its left; a push of the
// stick to the right takes the camera round to its right, as a game's camera stick does. The wheel or a
// push up zooms in.
fn to_command(r: Readings, t: camera::Tuning, stick_deadzone: f32, seconds: f32) -> camera::Command {
    let stick = float2 { bindings::deadzone(r.stick.x, stick_deadzone), bindings::deadzone(r.stick.y, stick_deadzone) };
    return camera::Command {
        turn_degrees: -r.drag.x * t.degrees_per_pixel + stick.x * t.stick_degrees_per_second * seconds,
        zoom_steps:   r.wheel - stick.y * t.stick_steps_per_second * seconds,
        recentre:     r.recentre,
    };
}
