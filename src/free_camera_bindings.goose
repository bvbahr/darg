// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a free camera command, as bindings.goose does for the simulation's.
// Keyboard, mouse and gamepad differ only here. Pure, so it is tested without a window.

namespace free_camera_bindings;

import bindings;
import free_camera;
import math;
import tuning;

// What the devices held at one frame. Sticks run -1 to 1 and triggers 0 to 1, both undeadened; the
// mouse's motion is in pixels, its wheel in notches; `pressed` keys are this frame's presses only.
struct Readings {
    forward:        bool,
    back:           bool,
    left:           bool,
    right:          bool,
    up:             bool,
    down:           bool,
    fast:           bool,
    looking:        bool,   // the mouse button that turns the view is held
    mouse_motion:   float2, // pixels, +x right, +y down the screen
    wheel:          f32,
    home:           bool,
    previous_start: bool,
    next_start:     bool,
    follow:         bool,
    move_stick:     float2, // +x right, +y down, as gamepads report
    look_stick:     float2,
    raise:          f32,
    lower:          f32,
}

fn to_command(r: Readings, t: free_camera::Tuning, input: tuning::Input, seconds: f32) -> free_camera::Command {
    let zone = input.stick_deadzone;
    let move = float3 {
        bindings::key_axis(r.right, r.left) + bindings::deadzone(r.move_stick.x, zone),
        bindings::key_axis(r.up, r.down) + r.raise - r.lower,
        bindings::key_axis(r.forward, r.back) - bindings::deadzone(r.move_stick.y, zone),
    };
    // Turning right is a negative yaw (right is -x, yaw turns forward towards +x); up the screen is up.
    var look = float2_0;
    if r.looking { look -= r.mouse_motion * radians(t.look_degrees_per_pixel); }
    let stick = float2 { bindings::deadzone(r.look_stick.x, zone), bindings::deadzone(r.look_stick.y, zone) };
    look -= stick * radians(t.stick_look_degrees_per_second) * seconds;
    return free_camera::Command {
        move:        float3 { clamp(move.x, -1.0, 1.0), clamp(move.y, -1.0, 1.0), clamp(move.z, -1.0, 1.0) },
        look:        look,
        fast:        r.fast,
        speed_steps: r.wheel,
        home:        r.home,
        next_start:  (if r.next_start { 1 } else { 0 }) - (if r.previous_start { 1 } else { 0 }),
        follow:      if r.follow { 1 } else { 0 },
    };
}
