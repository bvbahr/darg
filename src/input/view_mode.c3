// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Whether the devices drive the 4x4 or fly the free camera over the course: Tab switches. The same keys mean both,
// so inspecting hands the simulation an idle command and driving leaves the free camera where it is, and a key never
// does the two at once. Pure, so it is tested without a window.
module darg::input::view_mode;

import darg::input::bindings;
import darg::sim::command;
import darg::sim::tuning;
import darg::view::camera;
import darg::view::free_camera;

enum Mode
{
	DRIVE, // the devices drive the 4x4 and the follow camera trails it
	INSPECT, // the devices fly the free camera and the 4x4 is left idle
}

// The mode after a frame in which Tab was pressed `presses` times: each press switches, so two return to where it began.
fn Mode Mode.after(self, uint presses) => presses % 2 == 1 ? (self == DRIVE ? INSPECT : DRIVE) : self;

// What the simulation is told this frame: the command the driving bindings make of `readings` in drive mode, and nothing in
// inspect mode. The bindings are stateful (a held key steers a little further each frame), so they are not run at all
// while inspecting, and the steer they carried is let go of: neither one built up there nor one frozen from before the
// switch may be sent on the first frame back, with no key held. (Goose freezes it, and the car's wheels then come
// back at full lock after a long look round.)
fn command::Command Mode.drive(self, bindings::Readings readings, tuning::Input* input, bindings::KeySteer* held, float speed, float seconds)
{
	if (self != DRIVE)
	{
		*held = { };
		return command::IDLE;
	}
	return bindings::to_command(readings, input, held, speed, seconds);
}

// What the free camera is told this frame: `flying`, the command its bindings make, in inspect mode and nothing in drive
// mode.
fn free_camera::Command Mode.camera_command(self, free_camera::Command flying) => self == INSPECT ? flying : free_camera::IDLE;

// What the chase camera is told this frame: `viewing`, the command its bindings make, in drive mode and nothing in inspect
// mode, where the wheel, the right stick and the left button are the free camera's and not the chase camera's.
fn camera::Command Mode.chase_command(self, camera::Command viewing) => self == DRIVE ? viewing : camera::IDLE;
