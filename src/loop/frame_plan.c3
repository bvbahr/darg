// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a frame of the game asks of the simulation, and who decides it: the devices' commands and the clock's steps for a
// drive by hand, a script's commands and its whole frames for a scripted run. A script is the only source of commands
// (D-ZAA42NSQAI672DDV): while one plays, nothing the devices hold (the pedals, the reset, the handbrake, the reload, the view
// mode) reaches the simulation, and the frame's steps are counted by `Paced` and never capped. Pure, so a test hands it
// conflicting inputs; the frame loop in src/app/main.c3 only calls it.
module darg::loop::frame_plan;

import darg::input::bindings;
import darg::input::script;
import darg::input::view_mode;
import darg::loop::stepper;
import darg::sim::command;
import darg::sim::tuning;

// What the person holds in a frame, read from the devices whether or not a script plays.
struct Held
{
	bindings::Readings readings; // the driving keys and the pad
	bool handbrake; // the handbrake's key or button, which the inspect devices read
	bool reset; // R or the pad's button was pressed since the last frame
	bool reload; // F5 was pressed since the last frame
	view_mode::Mode mode; // driving or inspecting
}

// What a frame runs.
struct Plan
{
	command::Command command; // the frame's command, a reset in it asked once
	int steps; // the whole steps to run
	float alpha; // how far the frame's end is from the last step towards the next
	double frame_seconds; // the frame's length for the view's easing
	long script_frame; // under a script, the frame of it that this is, counted from 0
}

struct Source
{
	script::Script* script; // null: the devices drive
	stepper::Stepper stepper; // the clock's steps, for a drive by hand
	stepper::Paced paced; // a script's frames
	bindings::KeySteer key_steer; // what the keyboard's steer has reached
}

// A drive by hand at `step_hz`, or the run of `script` (not null) at its own frame rate.
fn Source source(
	int step_hz,
	script::Script* script
) => {
	.script = script,
	.stepper = stepper::create(step_hz),
	.paced = stepper::paced(step_hz, script ? script.frame_hz : 1),
};

// A drive that starts again, as a reload makes: the clock and the keyboard's steer begin anew. A script is never reloaded.
fn void Source.restart(&self, int step_hz)
{
	self.stepper = stepper::create(step_hz);
	self.key_steer = { };
}

// Whether F5 reads the documents again: not while a script plays, whose run the documents it started on must keep.
fn bool Source.reloads(&self, Held* held) => held.reload && self.script == null;

// The frame's command, steps and length. `speed` is the 4x4's, which the keyboard's steering assistance reads, and
// `wall_seconds` the time the frame took, which a script's frame does not use.
fn Plan Source.plan(&self, Held* held, tuning::Input* input, float speed, double wall_seconds)
{
	if (self.script)
	{
		long frame = self.paced.frame;
		return {
			.script_frame = frame,
			.command = self.script.command_at(frame),
			.steps = self.paced.advance(),
			.alpha = self.paced.alpha(),
			.frame_seconds = 1.0 / self.script.frame_hz,
		};
	}
	bindings::Readings readings = held.readings;
	readings.handbrake = readings.handbrake || held.handbrake;
	readings.reset = held.reset;
	return {
		.command = held.mode.drive(readings, input, &self.key_steer, speed, (float)wall_seconds),
		.steps = self.stepper.advance(wall_seconds),
		.alpha = self.stepper.alpha(),
		.frame_seconds = wall_seconds,
	};
}
