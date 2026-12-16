// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads the keyboard, the mouse and the gamepads through gfx. This is the only file that touches
// a device.

namespace devices;

import bindings;
import chase_bindings;
import free_camera_bindings;
import gfx;

// The pad the free camera reads: gfx fills the slots in the order pads connect.
let PAD_SLOT = 0;

// The pad that drives: the first connected one, or NO_PAD. A pad pulled out mid-drive leaves its slot,
// so the car is never left holding its last throttle; the next pad in takes over.
let NO_PAD = -1;

fn driving_pad() -> i64 {
    for slot in gfx::MAX_GAMEPADS {
        if gfx::gamepad_connected(slot) { return slot; }
    }
    return NO_PAD;
}

// The keys and the driving pad. Keyboard: W or Up drives, S or Down brakes and then reverses, A and D
// or Left and Right steer, Space holds the handbrake, R resets. Gamepad: the right trigger drives, the
// left brakes and reverses, the left stick steers, South (A) holds the handbrake, North (Y) resets.
fn poll() -> bindings::Readings {
    let slot = driving_pad();
    let connected = slot != NO_PAD;
    return bindings::Readings {
        forward:    gfx::key_down("W") || gfx::key_down("Up"),
        back:       gfx::key_down("S") || gfx::key_down("Down"),
        left:       gfx::key_down("A") || gfx::key_down("Left"),
        right:      gfx::key_down("D") || gfx::key_down("Right"),
        handbrake:  gfx::key_down("Space") || (connected && gfx::gamepad_down(slot, gfx::GAMEPAD_SOUTH)),
        reset:      gfx::key_pressed("R") || (connected && gfx::gamepad_pressed(slot, gfx::GAMEPAD_NORTH)),
        stick_x:    if connected { gfx::gamepad_axis(slot, gfx::AXIS_LEFT_X) } else { 0.0 },
        accelerate: if connected { gfx::gamepad_axis(slot, gfx::AXIS_RIGHT_TRIGGER) } else { 0.0 },
        brake:      if connected { gfx::gamepad_axis(slot, gfx::AXIS_LEFT_TRIGGER) } else { 0.0 },
    };
}

// What the mouse did this frame to look a thing over: how far it was dragged with the left button held,
// in pixels, and how many steps the wheel turned, away from the viewer positive.
struct Pointer { drag: float2, wheel: f32 }

fn pointer() -> Pointer {
    return Pointer { drag: if gfx::mouse_down(gfx::MOUSE_LEFT) { gfx::mouse_delta() } else { float2_0 },
                     wheel: gfx::mouse_wheel() };
}

// The chase camera's devices while driving: the mouse dragged with its left button and its wheel, and the
// driving pad's right stick; C or the right stick's click puts it back behind.
fn poll_chase() -> chase_bindings::Readings {
    let slot = driving_pad();
    let connected = slot != NO_PAD;
    let pointer = pointer();
    return chase_bindings::Readings {
        drag:  pointer.drag,
        wheel: pointer.wheel,
        stick: if connected { float2 { gfx::gamepad_axis(slot, gfx::AXIS_RIGHT_X), gfx::gamepad_axis(slot, gfx::AXIS_RIGHT_Y) } }
                  else { float2_0 },
        recentre: gfx::key_pressed("C") || (connected && gfx::gamepad_pressed(slot, gfx::GAMEPAD_RIGHT_STICK)),
    };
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
