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

// The chassis's roll, its left side up positive: a car turning left leans outward, so it reads positive.
fn float roll(harness::Sample* sample) => math::asin(maths::rotate(sample.chassis.q, harness::LEFT).y);

// How fast the chassis moves over the ground, whichever way it points.
fn float ground_speed(harness::Sample* sample) => math::sqrt(sample.velocity.x * sample.velocity.x + sample.velocity.z * sample.velocity.z);

// Speed across the car, along its own left.
fn float sideways(harness::Sample* sample) => maths::dot(maths::vector(sample.velocity), maths::rotate(sample.chassis.q, harness::LEFT));

// The angle between where the chassis points and where it moves, to its left positive.
fn float sideslip(harness::Sample* sample) => math::atan2(sideways(sample), speed(sample));

// One reading of a sample, for `mean_of`.
alias Reading = fn float(harness::Sample*);

// The mean of `reading` over the samples from `from` to `to` seconds.
fn float mean_of(List{harness::Sample}* trace, float from, float to, Reading reading)
{
	float total;
	int count;
	foreach (&sample : *trace)
	{
		if (sample.time >= from - 1.0e-4f && sample.time <= to + 1.0e-4f)
		{
			total += reading(sample);
			count++;
		}
	}
	return total / (float)count;
}

// The mean pitch over the samples from `from` to `to` seconds.
fn float mean_pitch(List{harness::Sample}* trace, float from, float to) => mean_of(trace, from, to, &pitch);

// The horizontal acceleration of the chassis over a window, from the change of its world velocity at each step, split at each step
// by that step's own axes and then averaged: `along` the travel direction, `across` it to the left (the centripetal part of a
// left turn), and `chassis_lateral` along the chassis's own left. Splitting the window's net change by one direction would bias a
// turn; braking shows only in `along`.
struct Acceleration
{
	float along;
	float across;
	float chassis_lateral;
	int steps;
}

fn Acceleration mean_acceleration(List{harness::Sample}* trace, float from, float to)
{
	Acceleration sum;
	for (sz i = 0; i + 1 < trace.len(); i++)
	{
		harness::Sample* a = &(*trace)[i];
		harness::Sample* b = &(*trace)[i + 1];
		if (a.time < from - 1.0e-4f || b.time > to + 1.0e-4f) continue;
		float[<3>] accel = { b.velocity.x - a.velocity.x, 0.0f, b.velocity.z - a.velocity.z };
		accel /= b.time - a.time;
		float[<3>] mean = { a.velocity.x + b.velocity.x, 0.0f, a.velocity.z + b.velocity.z };
		float[<3>] along = mean / mean.length();
		float[<3>] left = { along.z, 0.0f, -along.x };
		float[<3>] chassis_left = (maths::rotate(a.chassis.q, harness::LEFT) + maths::rotate(b.chassis.q, harness::LEFT)) * 0.5f;
		sum.along += maths::dot(accel, along);
		sum.across += maths::dot(accel, left);
		sum.chassis_lateral += maths::dot(accel, chassis_left);
		sum.steps++;
	}
	float n = (float)sum.steps;
	return { .along = sum.along / n, .across = sum.across / n, .chassis_lateral = sum.chassis_lateral / n, .steps = sum.steps };
}

// The curvature the car travels on over the samples from `from` to `to` seconds, a left turn positive: the direction of travel's
// turn over the distance covered over the ground, so a slide's real path counts and not what the car points at.
fn float path_curvature(List{harness::Sample}* trace, float from, float to)
{
	harness::Sample* first = at_time(trace, from);
	harness::Sample* last = at_time(trace, to);
	float turned = math::atan2(last.velocity.x, last.velocity.z) - math::atan2(first.velocity.x, first.velocity.z);
	if (turned > (float)math::PI) turned -= 2.0f * (float)math::PI;
	if (turned < -(float)math::PI) turned += 2.0f * (float)math::PI;
	float distance;
	for (sz i = 0; i + 1 < trace.len(); i++)
	{
		harness::Sample* a = &(*trace)[i];
		harness::Sample* b = &(*trace)[i + 1];
		if (a.time < from - 1.0e-4f || b.time > to + 1.0e-4f) continue;
		float dx = b.chassis.p.x - a.chassis.p.x;
		float dz = b.chassis.p.z - a.chassis.p.z;
		distance += math::sqrt(dx * dx + dz * dz);
	}
	return turned / distance;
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
