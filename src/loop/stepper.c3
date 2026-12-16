// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Turns the frame clock into whole fixed steps. This is the only place frame time meets the simulation, and it hands
// the simulation a count of steps, never a duration. It is handed the frame's duration, and reads no clock itself.
module darg::loop::stepper;

// The most steps one frame may run. A frame that took longer than this many steps (a stall, a debugger) drops the
// rest instead of spiralling into ever longer frames.
const int MAX_STEPS_PER_FRAME = 8;

struct Stepper
{
	double step_seconds;
	double pending;
}

fn Stepper create(int step_hz) => { .step_seconds = 1.0 / step_hz, .pending = 0.0 };

// Takes a frame's duration and returns how many steps to run for it.
fn int Stepper.advance(&self, double frame_seconds)
{
	self.pending += frame_seconds;
	int steps = 0;
	while (self.pending >= self.step_seconds && steps < MAX_STEPS_PER_FRAME)
	{
		self.pending -= self.step_seconds;
		steps++;
	}
	if (self.pending >= self.step_seconds) self.pending = 0.0;
	return steps;
}

// How far the frame sits from the last step towards the next, from 0 up to 1: the interpolation weight between a
// pose's previous and current values.
fn float Stepper.alpha(&self) => (float)(self.pending / self.step_seconds);
