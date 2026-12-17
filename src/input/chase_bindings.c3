// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a command to the chase camera while driving: the mouse and the gamepad's right stick turn
// it round the 4x4 and zoom it. It sits on the input side and its command is view state, so nothing of it reaches
// src/sim (D-F3G7J4PTL2L7V7IN); it is pure, so it is tested without a window.
module darg::input::chase_bindings;

import darg::input::bindings;
import darg::view::camera;
import darg::view::look;

// What the devices held at one frame, as they report it. `recentre` is this frame's press only.
struct Readings
{
	float[<2>] drag; // pixels the mouse moved with its left button held, +x right, +y down
	float wheel; // notches the mouse wheel turned, away from the viewer positive
	float[<2>] stick; // the right stick, +x right, +y down, undeadened
	bool recentre;
}

// The command for this frame's readings `readings`, `seconds` long, the stick's deadzone being `stick_deadzone`. A drag
// to the right turns the 4x4 to the right on the screen, as the showroom's orbit does, taking the camera round to its left;
// a push of the stick to the right takes the camera round to its right, as a game's camera stick does (D-76YBHRUV3EERDRE6).
// The wheel or a push up zooms in.
fn camera::Command to_command(Readings readings, look::CameraTuning* tuning, float stick_deadzone, float seconds)
{
	float[<2>] stick = { bindings::deadzone(readings.stick.x, stick_deadzone), bindings::deadzone(readings.stick.y, stick_deadzone) };
	return {
		.turn_degrees = -readings.drag.x * tuning.degrees_per_pixel + stick.x * tuning.stick_degrees_per_second * seconds,
		.zoom_steps = readings.wheel - stick.y * tuning.stick_steps_per_second * seconds,
		.recentre = readings.recentre,
	};
}
