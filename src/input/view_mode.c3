// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Whether the devices drive the stand-in or fly the free camera over the course: Tab switches. The same keys mean both,
// so inspecting hands the simulation an idle command and driving leaves the free camera where it is, and a key never
// does the two at once. Pure, so it is tested without a window.
module darg::input::view_mode;

import darg::sim::command;
import darg::view::free_camera;

enum Mode
{
	DRIVE, // the devices drive the stand-in and the follow camera trails it
	INSPECT, // the devices fly the free camera and the stand-in is left idle
}

// The mode after a frame in which Tab was pressed or not.
fn Mode Mode.after(self, bool switched) => switched ? (self == DRIVE ? INSPECT : DRIVE) : self;

// What the simulation is told this frame: `driving`, the command the devices make of the keys, in drive mode and nothing
// in inspect mode.
fn command::Command Mode.simulation_command(self, command::Command driving) => self == DRIVE ? driving : command::IDLE;

// What the free camera is told this frame: `flying`, the command its bindings make, in inspect mode and nothing in drive
// mode.
fn free_camera::Command Mode.camera_command(self, free_camera::Command flying) => self == INSPECT ? flying : free_camera::IDLE;
