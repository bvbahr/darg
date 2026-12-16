// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a sample says about how the car moves, in the car's own terms (Goose's tests/motion.goose). Angles are radians; a left
// turn is positive heading, nose up is positive pitch. The frame is skelly's: +z forward, +x to the left, +y up.
module darg::box_car::motion;

import darg::box_car::car;
import darg::box_car::fenders;
import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::spec;
import darg::physics;
import std::collections::list;
import std::math;

const float[<3>] FORWARD = { 0.0f, 0.0f, 1.0f };

// Where the chassis points.
fn float[<3>] forward(harness::Sample* sample) => maths::rotate(sample.chassis.q, FORWARD);

// The chassis's heading, a left turn positive.
fn float heading(harness::Sample* sample)
{
	float[<3>] ahead = forward(sample);
	return math::atan2(ahead.x, ahead.z);
}

// The chassis's pitch, nose up positive.
fn float pitch(harness::Sample* sample) => math::asin(forward(sample).y);

// ---- W6: what a run did to the chassis and the tub (Goose's tests/motion.goose) ----

const float[<3>] UP = { 0.0f, 1.0f, 0.0f };

// The angle in degrees between the chassis's up and the world's, so an upside-down car reads 180.
fn float lean_degrees(Transform at) => math::acos(math::clamp(maths::rotate(at.q, UP).y, -1.0f, 1.0f)) * 180.0f / (float)math::PI;

fn bool finite3(physics::Vec3 v) => math::is_finite(v.x) && math::is_finite(v.y) && math::is_finite(v.z);

fn bool finite_vector(float[<3>] v) => math::is_finite(v.x) && math::is_finite(v.y) && math::is_finite(v.z);

fn bool finite_at(Transform at) => finite3(at.p) && math::is_finite(at.q.v.x) && math::is_finite(at.q.v.y) && math::is_finite(at.q.v.z) && math::is_finite(at.q.s);

// Whether every number of the sample is finite, the chassis's and each wheel's: a world that has blown up fails this.
fn bool finite(harness::Sample* sample)
{
	bool ok = finite_at(sample.chassis) && finite3(sample.velocity) && finite3(sample.angular_velocity);
	foreach (i, state : sample.wheels)
	{
		ok = ok && finite_at(sample.bodies[i]);
		ok = ok && finite3(sample.body_velocities[i]) && finite3(sample.body_angular_velocities[i]);
		ok = ok && finite_vector(state.friction_force);
		ok = ok && math::is_finite(state.travel) && math::is_finite(state.spin_speed) && math::is_finite(state.steering_angle);
		ok = ok && math::is_finite(state.load) && math::is_finite(state.separation) && math::is_finite(state.angular_separation);
		ok = ok && math::is_finite(state.step_impulse);
	}
	return ok;
}

// A point of the world in the chassis's frame.
fn float[<3>] to_chassis(Transform chassis, physics::Vec3 point)
{
	physics::Quat back = { maths::plain(-maths::vector(chassis.q.v)), chassis.q.s };
	return maths::rotate(back, maths::vector(point) - maths::vector(chassis.p));
}

// The deepest a tyre's sphere centred at `hub` (the world's) is inside the tub, positive when it overlaps it, which only the
// joint's filter keeps from being a contact.
fn float depth_in_tub(spec::Spec* spec, harness::Sample* sample, physics::Vec3 hub)
{
	return fenders::sphere_depth_in_box(spec.tub_position, spec.tub_half, to_chassis(sample.chassis, hub), spec.tyre_radius);
}

// The lowest the tub's corners get above level ground at y = 0, as the car pitches and rolls.
fn float tub_clearance(spec::Spec* spec, harness::Sample* sample)
{
	float lowest = math::FLOAT_MAX;
	for (int corner = 0; corner < car::TUB_CORNERS; corner++)
	{
		float[<3>] at = maths::vector(sample.chassis.p) + maths::rotate(sample.chassis.q, spec.tub_corner(corner));
		lowest = math::min(lowest, at.y);
	}
	return lowest;
}

// Speed along the car's own forward, signed.
fn float speed(harness::Sample* sample) => maths::dot(maths::vector(sample.velocity), forward(sample));

// The first sample at or after `seconds`, or the last.
fn harness::Sample* at_time(List{harness::Sample}* trace, float seconds)
{
	foreach (&sample : *trace)
	{
		if (sample.time >= seconds - 1.0e-4f) return sample;
	}
	return &(*trace)[trace.len() - 1];
}

// The mean pitch over the samples from `from` to `to` seconds.
fn float mean_pitch(List{harness::Sample}* trace, float from, float to)
{
	float total;
	int count;
	foreach (&sample : *trace)
	{
		if (sample.time >= from - 1.0e-4f && sample.time <= to + 1.0e-4f)
		{
			total += pitch(sample);
			count++;
		}
	}
	return total / (float)count;
}

// An angle in radians as degrees.
fn float degrees(float radians) => radians * 180.0f / (float)math::PI;

// The largest steering angle either rear wheel reaches over the trace, in degrees: the rear axle's lock is a soft constraint at
// a zero limit, so how far it gives is measured, not assumed.
fn float rear_steering_error(List{harness::Sample}* trace)
{
	float worst;
	foreach (&sample : *trace)
	{
		worst = math::max(worst, math::abs(sample.wheels[2].steering_angle));
		worst = math::max(worst, math::abs(sample.wheels[3].steering_angle));
	}
	return degrees(worst);
}

// ---- where a landing leaves the car (W8, Goose's tests/motion.goose) ----

// The chassis's roll, its left side up positive.
fn float roll(harness::Sample* sample) => math::asin(maths::rotate(sample.chassis.q, harness::LEFT).y);
