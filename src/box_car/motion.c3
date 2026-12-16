// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a sample says about how the car moves, in the car's own terms (Goose's tests/motion.goose). Angles are radians; a left
// turn is positive heading, nose up is positive pitch. The frame is skelly's: +z forward, +x to the left, +y up.
module darg::box_car::motion;

import darg::box_car::harness;
import darg::box_car::maths;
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
