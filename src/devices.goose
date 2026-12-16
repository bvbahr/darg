// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads the keyboard, the mouse and the first gamepad through gfx. This is the only file that touches a
// device.

namespace devices;

import bindings;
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
