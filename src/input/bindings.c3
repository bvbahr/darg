// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How raw device readings become a command. Keyboard and gamepad differ only here, in what they say; the simulation
// cannot tell them apart. Pure, so it is tested without a window.
//
// A key is all or nothing, where a stick is held anywhere between, so a key's steer is helped: it turns towards the
// lock at a rate and returns to centre at another, and the faster the car the less of the lock it reaches, as a
// driver's hands would. The stick is the driver's own and is passed as it is. This help lives here, on the input side
// of the command boundary (D-F3G7J4PTL2L7V7IN), and takes the frame's time and the last step's speed as arguments.
module darg::input::bindings;

import darg::sim::command;
import darg::sim::tuning;
import std::math;

// What the devices held at one frame. Triggers run 0 to 1, the stick -1 to 1, both undeadened; a gamepad that is not
// connected reads as all zeros. The handbrake is held, and the reset is this frame's press and not a state.
struct Readings
{
	bool forward;
	bool back;
	bool left;
	bool right;
	bool handbrake;
	bool reset;
	float stick_x;
	float accelerate;
	float brake;
}

// What the keyboard's steer has reached, carried from frame to frame: -1 to 1, to the right positive.
struct KeySteer
{
	float value;
}

// The command for this frame's readings `readings`, `seconds` long, with the car going at `speed` m/s; moves the
// keyboard's steer `held` on.
fn command::Command to_command(Readings readings, tuning::Input* input, KeySteer* held, float speed, float seconds)
{
	held.value = key_steer(held.value, key_axis(readings.right, readings.left), input, speed, seconds);
	return {
		.throttle = math::clamp(key_value(readings.forward) + deadzone(readings.accelerate, input.trigger_deadzone), 0.0f, 1.0f),
		.brake = math::clamp(key_value(readings.back) + deadzone(readings.brake, input.trigger_deadzone), 0.0f, 1.0f),
		.steer = math::clamp(held.value + deadzone(readings.stick_x, input.stick_deadzone), -1.0f, 1.0f),
		.handbrake = key_value(readings.handbrake),
		.reset = readings.reset,
	};
}

// The keyboard's steer a frame of `seconds` on from `now`, the keys asking for `asked` (-1, 0 or 1) at `speed`:
// towards the lock the speed allows at the turning rate, and back towards centre at the centring rate, never past
// where it is going. A frame that turns the other way is split at centre: the way back to it takes the centring
// rate's time, and only what is left of the frame turns at the steering rate, so a long frame and short ones agree.
fn float key_steer(float now, float asked, tuning::Input* input, float speed, float seconds)
{
	float target = asked * lock_share(input, speed);
	float left = seconds;
	if (target * now < 0.0f)
	{
		float to_centre = math::abs(now) * input.centre_seconds;
		if (to_centre >= left) return now - math::sign(now) * left / input.centre_seconds;
		left -= to_centre;
		now = 0.0f;
	}
	bool returning = math::abs(target) < math::abs(now);
	float rate = 1.0f / (returning ? input.centre_seconds : input.steer_seconds);
	float reach = rate * left;
	return now + math::clamp(target - now, -reach, reach);
}

// The share of the lock a held key reaches at `speed`: all of it standing still, half at the tuning's half-lock
// speed, and less beyond.
fn float lock_share(tuning::Input* input, float speed) => 1.0f / (1.0f + math::abs(speed) / input.half_lock_speed);

fn float key_value(bool down) => down ? 1.0f : 0.0f;

fn float key_axis(bool positive, bool negative) => key_value(positive) - key_value(negative);

// Zero inside the deadzone, then rescaled so the axis still reaches 1 at full deflection.
fn float deadzone(float value, float zone)
{
	float size = math::abs(value);
	if (size <= zone) return 0.0f;
	return math::sign(value) * (size - zone) / (1.0f - zone);
}
