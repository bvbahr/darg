// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a frame's command holds that must reach exactly one step: a press. A held pedal is the same on every step of a
// frame, but a reset is asked once, so a frame of several steps hands it to the first only, and a frame too short for a
// step keeps it for the next one that has a step (D-F3G7J4PTL2L7V7IN: input reaches the simulation only as commands).
module darg::loop::carry;

import darg::sim::command;

struct Carry
{
	bool reset;
}

// Takes in this frame's command, before the stepper says how many steps the frame has: a press in it waits for a step.
fn void Carry.note(&self, command::Command frame)
{
	if (frame.reset) self.reset = true;
}

// The command for step `index` of the frame (0 for the first): the frame's own, but for the reset, which only the first step
// of the frame that has one takes, and which is then no longer carried.
fn command::Command Carry.for_step(&self, command::Command frame, int index)
{
	command::Command step = frame;
	step.reset = false;
	if (index == 0 && self.reset)
	{
		step.reset = true;
		self.reset = false;
	}
	return step;
}
