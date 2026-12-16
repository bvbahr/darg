// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Reads the keyboard and the gamepad through SDL3. This is the only file that touches a device; what it reads becomes
// `bindings::Readings`, and the bindings make the command.
module darg::app::devices;

import darg::input::bindings;
import sdl3;
import std::math;

// A gamepad's axes run over the range of a short.
const float AXIS_RANGE = 32767.0f;

struct Devices
{
	SdlGamepad* pad;
}

// Opens the first connected gamepad, if there is one. Called at start and whenever one is added or removed, so a pad
// pulled out mid-drive never leaves the car holding its last throttle.
fn void Devices.rescan(&self)
{
	if (self.pad)
	{
		sdl3::closeGamepad(self.pad);
		self.pad = null;
	}
	int count;
	SdlJoystickID* ids = sdl3::getGamepads(&count);
	if (!ids) return;
	if (count > 0) self.pad = sdl3::openGamepad(ids[0]);
	stdinc::free(ids);
}

fn void Devices.close(&self)
{
	if (self.pad) sdl3::closeGamepad(self.pad);
	self.pad = null;
}

// The keys and the pad. Keyboard: W or Up drives, S or Down brakes, A and D or Left and Right steer. Gamepad: the
// right trigger drives, the left brakes, the left stick steers.
fn bindings::Readings Devices.poll(&self)
{
	bool* keys = sdl3::getKeyboardState(null);
	bindings::Readings readings = {
		.forward = keys[(int)SdlScancode.W] || keys[(int)SdlScancode.UP],
		.back = keys[(int)SdlScancode.S] || keys[(int)SdlScancode.DOWN],
		.left = keys[(int)SdlScancode.A] || keys[(int)SdlScancode.LEFT],
		.right = keys[(int)SdlScancode.D] || keys[(int)SdlScancode.RIGHT],
	};
	if (self.pad)
	{
		readings.stick_x = axis(self.pad, SdlGamepadAxis.LEFTX);
		readings.accelerate = axis(self.pad, SdlGamepadAxis.RIGHT_TRIGGER);
		readings.brake = axis(self.pad, SdlGamepadAxis.LEFT_TRIGGER);
	}
	return readings;
}

fn float axis(SdlGamepad* pad, SdlGamepadAxis axis) => math::clamp((float)sdl3::getGamepadAxis(pad, axis) / AXIS_RANGE, -1.0f, 1.0f);
