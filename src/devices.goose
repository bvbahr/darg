// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads the keyboard, the mouse and the first gamepad through gfx. This is the only file that touches
// a device.

namespace devices;

import bindings;
import free_camera_bindings;
import gfx;

// The pad that drives: gfx fills the slots in the order pads connect.
let PAD_SLOT = 0;

fn poll() -> bindings::Readings {
    return bindings::Readings {
        forward:    gfx::key_down("W") || gfx::key_down("Up"),
        back:       gfx::key_down("S") || gfx::key_down("Down"),
        left:       gfx::key_down("A") || gfx::key_down("Left"),
        right:      gfx::key_down("D") || gfx::key_down("Right"),
        stick_x:    gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_LEFT_X),
        accelerate: gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_RIGHT_TRIGGER),
        brake:      gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_LEFT_TRIGGER),
    };
}

// What the mouse did this frame to look a thing over: how far it was dragged with the left button held,
// in pixels, and how many steps the wheel turned, away from the viewer positive.
struct Pointer { drag: float2, wheel: f32 }

fn pointer() -> Pointer {
    return Pointer { drag: if gfx::mouse_down(gfx::MOUSE_LEFT) { gfx::mouse_delta() } else { float2_0 },
                     wheel: gfx::mouse_wheel() };
}

// The free camera's devices. Holding the right mouse button turns the view, with the cursor captured
// so the motion is not stopped by the window's edge.
fn poll_free_camera() -> free_camera_bindings::Readings {
    let looking = gfx::mouse_down(gfx::MOUSE_RIGHT);
    if looking != gfx::mouse_relative() { gfx::set_mouse_relative(looking); }
    return free_camera_bindings::Readings {
        forward:        gfx::key_down("W") || gfx::key_down("Up"),
        back:           gfx::key_down("S") || gfx::key_down("Down"),
        left:           gfx::key_down("A") || gfx::key_down("Left"),
        right:          gfx::key_down("D") || gfx::key_down("Right"),
        up:             gfx::key_down("E") || gfx::key_down("Space"),
        down:           gfx::key_down("Q") || gfx::key_down("Left Ctrl"),
        fast:           gfx::key_down("Left Shift") || gfx::gamepad_down(PAD_SLOT, gfx::GAMEPAD_RIGHT_SHOULDER),
        looking:        looking,
        mouse_motion:   gfx::mouse_delta(),
        wheel:          gfx::mouse_wheel(),
        home:           gfx::key_pressed("Home"),
        previous_start: gfx::key_pressed("["),
        next_start:     gfx::key_pressed("]"),
        follow:         gfx::key_pressed("T"),
        move_stick: float2 { gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_LEFT_X),
                             gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_LEFT_Y) },
        look_stick: float2 { gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_RIGHT_X),
                             gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_RIGHT_Y) },
        raise: gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_RIGHT_TRIGGER),
        lower: gfx::gamepad_axis(PAD_SLOT, gfx::AXIS_LEFT_TRIGGER),
    };
}

// Frees the cursor the free camera captured: once it is no longer polled, nothing else would.
fn release_mouse() {
    if gfx::mouse_relative() { gfx::set_mouse_relative(false); }
}
