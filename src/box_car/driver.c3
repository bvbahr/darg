// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the box car answers a command (D-F3G7J4PTL2L7V7IN): what each wheel is asked for by the pedals, the handbrake and the
// steering, as Goose's car answered its controls. The drive is the scenarios' constant torque and not an engine's curve
// (D-ONPBCD7BAKR2L2P6), and a brake beats the throttle.
module darg::box_car::driver;

import darg::box_car::spec;
import darg::box_car::wheel;
import darg::sim::command;
import std::math;

// The road speed the constant drive's wheels are driven towards: above any the scenarios reach, and low enough that a wheel
// spinning free of the road turns well under a radian a sub-step. A tyre spun at an engine's redline through no gearing sinks
// into the ground, as the contact's anchors turn away from the ground within the step (D-ONPBCD7BAKR2L2P6).
const float CONSTANT_DRIVE_TOP_SPEED = 40.0f; // m/s

// The torque at each wheel the constant drive gives at full throttle: skelly's peak 400 N m through third gear 1.4 and final
// drive 3.5 over four wheels, a middling pull the spin clamp's speed is reached under (Goose, tests/scenario.goose).
const float STEADY_TORQUE = 490.0f; // N m

// What each wheel is asked for under `command`: a brake or the handbrake holds it at a stop with their torques added, else
// the throttle drives it towards the top speed with its share of the steady torque, and with neither it turns free.
fn wheel::Command[spec::WHEELS] commands(spec::Spec* spec, command::Command asked, float drive_torque = STEADY_TORQUE)
{
	command::Command held = asked.clamped();
	float[spec::WHEELS] angles = steering_angles(spec, held.steer);
	wheel::Command[spec::WHEELS] each;
	foreach (i, &ask : each)
	{
		spec::Wheel* corner = &spec.wheels[i];
		float braking = held.brake * corner.pedal + held.handbrake * corner.handbrake;
		ask.steer_angle = angles[i];
		if (braking > 0.0f)
		{
			ask.spin_torque = braking;
		}
		else if (held.throttle > 0.0f)
		{
			ask.spin_speed = CONSTANT_DRIVE_TOP_SPEED / spec.tyre_radius;
			ask.spin_torque = held.throttle * drive_torque;
		}
	}
	return each;
}

// The joint angle each wheel is turned to by a steer of `steer`, from -1 to 1 towards the vehicle's right. A joint's positive
// angle turns its wheel to the left (W0), so a right turn is a negative angle. The steer scales the tangent of the centre-line wheel's
// angle, the lock's at full steer, as Goose's rig does, and not the angle itself. The inner wheel of the turn takes the inner
// Ackermann angle for the centre-line wheel's, and the outer wheel the outer one, each about its own turning radius. The unsteered
// wheels are not turned.
fn float[spec::WHEELS] steering_angles(spec::Spec* spec, float steer)
{
	float turn = math::abs(steer) * math::tan(spec.steering_lock);
	float wheelbase = spec.wheelbase();
	float inner = math::atan(wheelbase * turn / (wheelbase - spec.half_track() * turn));
	float outer = math::atan(wheelbase * turn / (wheelbase + spec.half_track() * turn));
	float[spec::WHEELS] angles;
	foreach (i, &angle : angles)
	{
		if (!spec.wheels[i].steered) continue;
		bool right = spec.wheels[i].hub.x < 0.0f;
		bool inside = right == (steer > 0.0f);
		float size = inside ? inner : outer;
		*angle = steer > 0.0f ? -size : size;
	}
	return angles;
}
