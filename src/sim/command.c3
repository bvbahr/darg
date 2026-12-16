// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The input-command boundary: everything a player can ask of the simulation, as plain data. Devices become commands
// on the input side (src/input); the simulation only ever sees this, so a server, a replay or a test can drive it
// with no window (D-F3G7J4PTL2L7V7IN).
module darg::sim::command;

// The pedals run from 0 to 1 and steer from -1 to 1 towards the vehicle's right, as frame.c3 defines it.
struct Command
{
	float throttle;
	float brake;
	float steer;
}

const Command IDLE = { };
