// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Turns the frame clock into whole fixed steps. This is the only place frame time meets the simulation, and it hands
// the simulation a count of steps, never a duration. It is handed the frame's duration, and reads no clock itself.
module darg::loop::stepper;

import std::math;

// The longest a frame may catch the simulation up, in sixtieths of a second: a frame that took longer (a stall, a
// debugger) drops the time beyond it instead of spiralling into ever longer frames. A length of time and not a count of
// steps, so a faster step does not shrink it.
const int CATCH_UP_SIXTIETHS = 8;
const int SIXTIETHS = 60;

struct Stepper
{
	double step_seconds;
	double pending;
	// The most steps one frame runs: the whole steps the catch-up time holds, never fewer than one so that every step rate
	// still advances under a stall.
	int budget;
}

fn Stepper create(int step_hz) => { .step_seconds = 1.0 / step_hz, .pending = 0.0, .budget = max_steps(step_hz) };

// The whole steps of `CATCH_UP_SIXTIETHS` sixtieths of a second at `step_hz`, and at least one.
fn int max_steps(int step_hz)
{
	int whole = step_hz * CATCH_UP_SIXTIETHS / SIXTIETHS;
	return whole < 1 ? 1 : whole;
}

// Takes a frame's duration and returns how many steps to run for it. What a frame needs beyond the budget is dropped, but
// not the part of a step that is left over: that is carried, as it is when the budget is not reached, so that a stall
// leaves the interpolation where the clock stands.
fn int Stepper.advance(&self, double frame_seconds)
{
	self.pending += frame_seconds;
	int steps = 0;
	while (self.pending >= self.step_seconds && steps < self.budget)
	{
		self.pending -= self.step_seconds;
		steps++;
	}
	if (self.pending >= self.step_seconds) self.pending -= math::floor(self.pending / self.step_seconds) * self.step_seconds;
	return steps;
}

// How far the frame sits from the last step towards the next, from 0 up to 1: the interpolation weight between a
// pose's previous and current values.
fn float Stepper.alpha(&self) => (float)(self.pending / self.step_seconds);
