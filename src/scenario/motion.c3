// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What a sample says about how the car moves, in the car's own terms (Goose's tests/motion.goose). Angles are radians; a left
// turn is positive heading, nose up is positive pitch. The frame is skelly's: +z forward, +x to the left, +y up.
module darg::scenario::motion;

import darg::physics;
import darg::scenario::harness;
import darg::sim::mass;
import darg::sim::maths;
import darg::sim::rig;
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
fn float lean_degrees(Transform at) => lean_from_degrees(at, UP);

// The same against a ground whose normal is `normal`, as W12's banked ground has it.
fn float lean_from_degrees(Transform at, float[<3>] normal) => math::acos(math::clamp(maths::dot(maths::rotate(at.q, UP), normal), -1.0f, 1.0f)) * 180.0f / (float)math::PI;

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

// The relative slack of a timestamp against the step's grid.
const double CONTIGUOUS_TOLERANCE = 1.0e-9;

// The steps a run of `seconds` at `step_hz` takes, rounded as the scenario rounds them, or -1 for a run no one can ask for: a rate
// of zero or below, or a duration not finite, negative or too long to count.
fn long run_ticks(int step_hz, float seconds)
{
	if (step_hz <= 0 || !math::is_finite(seconds) || seconds < 0.0f || seconds * (float)step_hz > 1.0e9f) return -1;
	return (long)(seconds * (float)step_hz + 0.5f);
}

// Whether `trace` is exactly the run of `seconds` at `step_hz`: a rate above zero and a duration that is finite and not negative,
// more than the start, every timestamp finite, the first sample at the start, each later one exactly one step after the one
// before it (so none missing, repeated or out of order), and the last the run's own, tick round(seconds x step_hz), neither
// short of it nor past it. A reading that picks samples by their time would skip one a gap or a NaN hides, a run longer than
// asked has a stretch no gate asked for, and a figure read from none of the run must not pass for a measure.
fn bool contiguous(harness::Sample[] trace, int step_hz, float seconds)
{
	long ticks = run_ticks(step_hz, seconds);
	if (ticks < 0 || trace.len < 2 || (long)trace.len - 1 != ticks) return false;
	foreach (i, &sample : trace)
	{
		if (!math::is_finite(sample.time) || sample.tick != (int)i) return false;
		double expected = (double)harness::time_of((int)i, step_hz);
		if (math::abs((double)sample.time - expected) > CONTIGUOUS_TOLERANCE * math::max(1.0, math::abs(expected))) return false;
	}
	return true;
}

// Whether `trace` is a whole run, by `contiguous` over its own length, of at least `seconds`, counted in steps as `contiguous`
// counts them: the prerequisite of a reading that needs a stretch to settle in and does not care how much longer the run is.
fn bool reaches_at_least(harness::Sample[] trace, int step_hz, float seconds)
{
	long ticks = run_ticks(step_hz, seconds);
	if (ticks < 0 || trace.len < 2) return false;
	return (long)trace.len - 1 >= ticks && contiguous(trace, step_hz, (float)(trace.len - 1) / (float)step_hz);
}

// A point of the world in the chassis's frame.
fn float[<3>] to_chassis(Transform chassis, physics::Vec3 point)
{
	physics::Quat back = { maths::plain(-maths::vector(chassis.q.v)), chassis.q.s };
	return maths::rotate(back, maths::vector(point) - maths::vector(chassis.p));
}

const int BOX_CORNERS = 8;

// Corner `corner` (0 to 7) of the box of half extents `half` centred at `centre`: bit 0 of the index picks the high x, bit 1 the
// high y and bit 2 the high z.
fn float[<3>] box_corner(float[<3>] centre, float[<3>] half, int corner)
{
	float[<3>] sign = { corner & 1 ? 1.0f : -1.0f, corner & 2 ? 1.0f : -1.0f, corner & 4 ? 1.0f : -1.0f };
	return centre + sign * half;
}

// How far a sphere of `radius` centred at `point` is inside the box of half extents `half` centred at `centre`: positive when
// its surface is, and the centre's depth when the centre is inside.
fn float sphere_depth_in_box(float[<3>] centre, float[<3>] half, float[<3>] point, float radius)
{
	float[<3>] off = { math::abs(point.x - centre.x) - half.x, math::abs(point.y - centre.y) - half.y, math::abs(point.z - centre.z) - half.z };
	float[<3>] outside = { math::max(off.x, 0.0f), math::max(off.y, 0.0f), math::max(off.z, 0.0f) };
	float inside = math::min(math::max(off.x, math::max(off.y, off.z)), 0.0f);
	return radius - (outside.length() + inside);
}

// A box of the build as the centre and half extents Box3D holds it by, in floats.
fn float[<3>] box_centre(mass::Box box) => (float[<3>])((box.min + box.max) * 0.5);

fn float[<3>] box_half(mass::Box box) => (float[<3>])((box.max - box.min) * 0.5);

// The deepest a tyre's sphere of `radius` centred at `hub` (the world's) is inside any of the chassis's boxes, positive when it
// overlaps one, which only the joint's filter keeps from being a contact.
fn float depth_in_chassis(mass::Box[] boxes, harness::Sample* sample, physics::Vec3 hub, float radius)
{
	float[<3>] local = to_chassis(sample.chassis, hub);
	float deepest = -math::FLOAT_MAX;
	foreach (box : boxes) deepest = math::max(deepest, sphere_depth_in_box(box_centre(box), box_half(box), local, radius));
	return deepest;
}

// A point in the chassis's frame, in the world.
fn float[<3>] to_world(Transform chassis, float[<3>] local) => maths::vector(chassis.p) + maths::rotate(chassis.q, local);

// The lowest the chassis's boxes' corners get above level ground at y = 0, as the car pitches and rolls.
fn float chassis_clearance(mass::Box[] boxes, harness::Sample* sample)
{
	float lowest = math::FLOAT_MAX;
	foreach (box : boxes)
	{
		for (int corner = 0; corner < BOX_CORNERS; corner++) lowest = math::min(lowest, to_world(sample.chassis, box_corner(box_centre(box), box_half(box), corner)).y);
	}
	return lowest;
}

// ---- W11: how far ahead the chassis reaches (Goose's tests/motion.goose, `chassis_front`) ----

// The furthest forward, along the world's z, the chassis's boxes reach.
fn float chassis_front(mass::Box[] boxes, harness::Sample* sample)
{
	float front = -math::FLOAT_MAX;
	foreach (box : boxes)
	{
		for (int corner = 0; corner < BOX_CORNERS; corner++) front = math::max(front, to_world(sample.chassis, box_corner(box_centre(box), box_half(box), corner)).z);
	}
	return front;
}

// The furthest forward a tyre of `radius` reaches: a sphere, so its centre and its radius.
fn float tyre_front(float radius, harness::Sample* sample)
{
	float front = -math::FLOAT_MAX;
	for (sz i = 0; i < rig::CORNERS; i++) front = math::max(front, sample.bodies[i].p.z + radius);
	return front;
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

// ---- W10: what a coast says of the wheel's shape (Goose's tests/wheel_shape_tests.goose) ----

// Every reading below is of a whole run of `seconds` at `step_hz` (`contiguous`), and is refused, false, from any other: a run
// that is short, long, gapped, reordered or empty has no last sample or step that a gate may read as the run's.

// The sample at step `tick` of a whole run of `seconds`, by its index, which is its tick.
fn bool coast_sample_at(harness::Sample[] trace, int step_hz, float seconds, int tick, harness::Sample** sample)
{
	if (!contiguous(trace, step_hz, seconds) || tick < 0 || (usz)tick >= trace.len) return false;
	*sample = &trace[tick];
	return true;
}

// How much of the speed `start` a run of `seconds` lost over the ground by its last sample, as a share of it.
fn bool coast_speed_lost(harness::Sample[] trace, int step_hz, float seconds, float start, float* lost)
{
	if (!contiguous(trace, step_hz, seconds)) return false;
	*lost = 1.0f - ground_speed(&trace[trace.len - 1]) / start;
	return true;
}

// The deceleration a run of `seconds` shows from the speed `start`: what it lost over the ground by its last sample, over the
// time between its first sample and its last.
fn bool coast_drag(harness::Sample[] trace, int step_hz, float seconds, float start, float* drag)
{
	if (!contiguous(trace, step_hz, seconds)) return false;
	*drag = (start - ground_speed(&trace[trace.len - 1])) / (trace[trace.len - 1].time - trace[0].time);
	return true;
}

// The vertical acceleration of the chassis from the change of its velocity over each step of `step` seconds, as Goose reads it:
// the mean of its square over the steps that begin at `from` seconds or later, and how many steps that was.
struct Roughness
{
	float mean_square;
	int steps;
}

fn bool coast_roughness(harness::Sample[] trace, int step_hz, float seconds, float from, Roughness* ride)
{
	if (!contiguous(trace, step_hz, seconds)) return false;
	float step = 1.0f / (float)step_hz;
	float sum;
	int count;
	for (usz i = 0; i + 1 < trace.len; i++)
	{
		harness::Sample* a = &trace[i];
		harness::Sample* b = &trace[i + 1];
		if (a.time < from) continue;
		float up = (b.velocity.y - a.velocity.y) / step;
		sum += up * up;
		count++;
	}
	*ride = { .mean_square = count > 0 ? sum / (float)count : 0.0f, .steps = count };
	return true;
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
