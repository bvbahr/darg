// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The input-command boundary: everything a player can ask of the simulation, as plain data. Devices become commands
// on the input side (src/input); the simulation only ever sees this, so a server, a replay or a test can drive it
// with no window (D-F3G7J4PTL2L7V7IN).
module darg::sim::command;

import std::math;

// The pedals and the handbrake run from 0 to 1 and steer from -1 to 1 towards the vehicle's right, as frame.c3 defines
// it. The handbrake is a lever and not a pedal: 0 is released, 1 fully pulled, and a command that leaves it out
// leaves it released. `reset` is a press and not a state: it asks the simulation to put the course back as it started and
// the car at its start, at rest, on the step that takes it, and a command that leaves it out asks for nothing.
struct Command
{
	float throttle;
	float brake;
	float steer;
	float handbrake;
	bool reset;
}

const Command IDLE = { };

// The command with each value held to its range: what the simulation obeys of one that asks for more.
fn Command Command.clamped(&self)
{
	return {
		.throttle = math::clamp(self.throttle, 0.0f, 1.0f),
		.brake = math::clamp(self.brake, 0.0f, 1.0f),
		.steer = math::clamp(self.steer, -1.0f, 1.0f),
		.handbrake = math::clamp(self.handbrake, 0.0f, 1.0f),
		.reset = self.reset,
	};
}
