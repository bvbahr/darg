// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a free camera command, as bindings.c3 does for the simulation's. Keyboard, mouse and
// gamepad differ only here. It sits on the input side, so nothing of it reaches src/sim (D-F3G7J4PTL2L7V7IN), and it is
// pure, so it is tested without a window.
module darg::input::free_camera_bindings;

import darg::input::bindings;
import darg::sim::frame;
import darg::sim::tuning;
import darg::view::free_camera;
import darg::view::look;
import std::math;

// What the devices held at one frame. Sticks run -1 to 1 and triggers 0 to 1, both undeadened; the mouse's motion is in
// pixels, its wheel in notches; the buttons `home`, `previous_start`, `next_start` and `follow` are this frame's
// presses only, and all but `home` count them.
struct Readings
{
	bool forward;
	bool back;
	bool left;
	bool right;
	bool up;
	bool down;
	bool fast;
	bool looking; // the mouse button that turns the view is held
	float[<2>] mouse_motion; // pixels, +x right, +y down the screen
	float wheel;
	bool home;
	int previous_start; // presses since the last frame, not whether there was one: two presses go two starts
	int next_start;
	int follow;
	float[<2>] move_stick; // +x right, +y down, as gamepads report
	float[<2>] look_stick;
	float raise;
	float lower;
}

// The command for this frame's readings `readings`, `seconds` long.
fn free_camera::Command to_command(Readings readings, look::FreeCameraTuning* tuning, tuning::Input* input, float seconds)
{
	float zone = input.stick_deadzone;
	frame::Vec3 move = {
		bindings::key_axis(readings.right, readings.left) + bindings::deadzone(readings.move_stick.x, zone),
		bindings::key_axis(readings.up, readings.down) + bindings::deadzone(readings.raise, input.trigger_deadzone) - bindings::deadzone(readings.lower, input.trigger_deadzone),
		bindings::key_axis(readings.forward, readings.back) - bindings::deadzone(readings.move_stick.y, zone),
	};
	// Turning right is a negative yaw (right is -x, and yaw turns forward towards +x); up the screen is up.
	float[<2>] look = { };
	if (readings.looking) look -= readings.mouse_motion * math::deg_to_rad(tuning.look_degrees_per_pixel);
	float[<2>] stick = { bindings::deadzone(readings.look_stick.x, zone), bindings::deadzone(readings.look_stick.y, zone) };
	look -= stick * math::deg_to_rad(tuning.stick_look_degrees_per_second) * seconds;
	return {
		.move = { math::clamp(move.x, -1.0f, 1.0f), math::clamp(move.y, -1.0f, 1.0f), math::clamp(move.z, -1.0f, 1.0f) },
		.look = look,
		.fast = readings.fast,
		.speed_steps = readings.wheel,
		.home = readings.home,
		.next_start = readings.next_start - readings.previous_start,
		.follow = readings.follow,
	};
}
