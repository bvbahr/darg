// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What the car's driver asks of it, and how a game's command becomes that (D-FPHPJDPBSYO2GXX2). The car takes controls and
// never reverses on the brake; only the conversion does, as a game's single brake pedal does, so the scenarios hand the car its
// controls below it and a held brake holds the car stopped.
module darg::sim::controls;

import darg::sim::command;

// Throttle from -1 (reverse) to 1, the pedal brake and the handbrake from 0 to 1, and steer from -1 (right lock) to 1 (left
// lock): the car's own sense, unlike a command's, whose steer is towards the right. A brake beats the throttle.
struct Controls
{
	float throttle;
	float brake;
	float handbrake;
	float steer;
}

const Controls COASTING = { };

// The controls for `asked` at the car's signed forward speed `speed` (positive along its nose), each held to its range. With the
// throttle off and a brake held, the brake drives backwards once the car is slower than `reverse_below`: the speed is signed, so
// a car already reversing keeps reversing, and a car rolling backwards faster than that is driven on, not braked.
fn Controls from_command(command::Command asked, float speed, float reverse_below)
{
	command::Command held = asked.clamped();
	bool reversing = held.brake > 0.0f && held.throttle == 0.0f && speed < reverse_below;
	return {
		.throttle = reversing ? -held.brake : held.throttle,
		.brake = reversing ? 0.0f : held.brake,
		.handbrake = held.handbrake,
		.steer = -held.steer,
	};
}
