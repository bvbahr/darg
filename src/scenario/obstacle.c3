// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// What W11 reads of a car that meets a wall, a strip or a step (Goose's tests/obstacle_tests.goose): whether anything pressed on
// the obstacle, how far the chassis and the tyres reached, and how the car ended against a step. Each reading is a function of
// the trace, so a trace made by hand can try it.
module darg::scenario::obstacle;

import darg::physics;
import darg::scenario::harness;
import darg::scenario::motion;
import darg::scenario::theory;
import darg::sim::mass;
import darg::sim::maths;
import darg::sim::rig;
import darg::sim::wheel;
import std::collections::list;
import std::math;

// A car standing at a step points within this of the way it came, in degrees.
const float HEADING_TOLERANCE = 15.0f;
// A car arrested at a step stands within this of its face.
const float STAND_OFF = 0.5f;
// The most of its approach speed a step may throw the car back at.
const float MAX_REBOUND = 0.15f;
// A car at rest after the step is slower over the ground than this, in m/s, for all of SETTLE_SECONDS.
const float SETTLED_SPEED = 0.05f;
const float SETTLE_SECONDS = 1.0f;
// How far past a wall's far face, in metres, the chassis must reach for the non-continuous control to show it went through.
const float TUNNELLED = 0.1f;
// A tyre's centre is up on a step when it is above the step's top by this share of its radius.
const float UP_ON = 0.9f;

// Whether anything pressed on `obstacle` in the last step: a contact impulse, not a nearness. The impulse is the step's whole, as
// a car stopped by a continuous hit may be pressed in an early sub-step only.
fn bool pressed_on(BodyId obstacle)
{
	CInt capacity = physics::body_get_contact_capacity(obstacle);
	if (capacity <= 0) return false;
	bool pressed;
	@pool()
	{
		ContactData[] contacts = mem::talloc_array(ContactData, (usz)capacity);
		CInt count = physics::body_get_contact_data(obstacle, contacts.ptr, capacity);
		for (int c = 0; c < count; c++)
		{
			for (int m = 0; m < contacts[c].manifold_count; m++)
			{
				Manifold* manifold = &contacts[c].manifolds[m];
				for (int p = 0; p < manifold.point_count; p++)
				{
					if (manifold.points[p].total_normal_impulse > 0.0f) pressed = true;
				}
			}
		}
	};
	return pressed;
}

// A run with an obstacle in the world, the wheels free, and whether the obstacle was pressed on at any step. The trace begins with
// the start.
struct Run
{
	bool pressed;
	List{harness::Sample} trace;
}

fn Run drive(harness::Scenario* scenario, BodyId obstacle, float seconds)
{
	Run run;
	run.trace.tinit();
	wheel::Command[rig::CORNERS] free;
	run.trace.push(scenario.sample());
	int steps = scenario.steps_for(seconds);
	for (int i = 0; i < steps; i++)
	{
		run.trace.push(scenario.step(free));
		run.pressed = run.pressed || pressed_on(obstacle);
	}
	return run;
}

// Whether every sample of the trace is finite, and the trace has one: a world that has blown up fails this.
fn bool all_finite(harness::Sample[] trace)
{
	if (trace.len == 0) return false;
	foreach (&sample : trace)
	{
		if (!motion::finite(sample)) return false;
	}
	return true;
}

// How far the chassis's boxes and the tyres have reached along z, over a trace and at its end. A trace with no sample reads
// nothing: `motion::contiguous` is what a gate asks first.
struct Reach
{
	float chassis_max;
	float tyre_max;
	float chassis_end;
	float tyre_end;
}

fn Reach reach_of(rig::Rig* rig, mass::Box[] boxes, harness::Sample[] trace)
{
	assert(trace.len > 0, "a reach is read from a trace with no sample");
	float radius = theory::tyre_radius(rig);
	Reach out = { .chassis_max = -math::FLOAT_MAX, .tyre_max = -math::FLOAT_MAX };
	foreach (&sample : trace)
	{
		out.chassis_max = math::max(out.chassis_max, motion::chassis_front(boxes, sample));
		out.tyre_max = math::max(out.tyre_max, motion::tyre_front(radius, sample));
	}
	harness::Sample* last = &trace[trace.len - 1];
	out.chassis_end = motion::chassis_front(boxes, last);
	out.tyre_end = motion::tyre_front(radius, last);
	return out;
}

// The deepest a tyre's sphere of `radius` gets into the box of half extents `half` centred at `centre`, over a trace.
fn float deepest_in_box(float radius, harness::Sample[] trace, float[<3>] centre, float[<3>] half)
{
	float deepest = -math::FLOAT_MAX;
	foreach (&sample : trace)
	{
		for (sz i = 0; i < rig::CORNERS; i++) deepest = math::max(deepest, motion::sphere_depth_in_box(centre, half, maths::vector(sample.bodies[i].p), radius));
	}
	return deepest;
}

// The furthest any wheel's hub is off its joint's line over the trace, in any direction: an unsigned magnitude, so it says how far
// the joint gave and not which way.
fn float largest_separation(harness::Sample[] trace)
{
	float largest;
	foreach (&sample : trace)
	{
		foreach (&state : sample.wheels) largest = math::max(largest, state.separation);
	}
	return largest;
}

// The furthest forward any wheel's hub gets of the tub, along the chassis's own forward, from where it stood at the start of the
// trace: signed, so a wheel that slides back reads negative, and a car that holds together reads zero.
fn float largest_slide_forward(harness::Sample[] trace)
{
	assert(trace.len > 0, "a slide is read from a trace with no sample");
	float largest = -math::FLOAT_MAX;
	foreach (&sample : trace)
	{
		for (sz i = 0; i < rig::CORNERS; i++)
		{
			float shift = motion::to_chassis(sample.chassis, sample.bodies[i].p).z - motion::to_chassis(trace[0].chassis, trace[0].bodies[i].p).z;
			largest = math::max(largest, shift);
		}
	}
	return largest;
}

// The fastest the car moves over the ground in the trace's last SETTLE_SECONDS.
fn float settle_speed(harness::Sample[] trace)
{
	float from = trace[trace.len - 1].time - SETTLE_SECONDS;
	float fastest;
	foreach (&sample : trace)
	{
		if (sample.time >= from) fastest = math::max(fastest, motion::ground_speed(sample));
	}
	return fastest;
}

// The furthest the chassis goes back from the furthest forward it reached, where it met the step.
fn float peak_rollback(harness::Sample[] trace)
{
	float furthest = -math::FLOAT_MAX;
	float rolled;
	foreach (&sample : trace)
	{
		furthest = math::max(furthest, sample.chassis.p.z);
		rolled = math::max(rolled, furthest - sample.chassis.p.z);
	}
	return rolled;
}

// The fastest the chassis moves back along z, as a positive speed.
fn float peak_rebound(harness::Sample[] trace)
{
	float fastest;
	foreach (&sample : trace) fastest = math::max(fastest, -sample.velocity.z);
	return fastest;
}

// A step: a box on the ground across the road.
struct Step
{
	float[<3>] centre;
	float[<3>] half;
}

fn float Step.height(&self) => 2.0f * self.half.y;

// Where the car meets it: the face's z.
fn float Step.face(&self) => self.centre.z - self.half.z;

// How a car ended against a step, from each wheel's own position and the axle it is on. A wheel is on top when its centre is above
// the step's top and inside its lateral and far-edge bounds. Climbed: all four are. Hung: the front axle's two are and the rear
// axle's two are short of the face. Arrested: none is on top and the chassis' front stands within STAND_OFF of the face.
// Rebounded: none is on top and the car stands further back. On every path the step threw the car back at most MAX_REBOUND of the
// speed it came at, the car rolled back from its furthest forward at most what a rebound at MAX_REBOUND coasts under rolling
// drag, and it has settled at rest pointing the way it came (`standing`). A car thrown back harder, rolled further, still moving
// or lying sideways is none of them.
struct Ending
{
	bool[rig::CORNERS] on_top;
	bool standing;
	bool climbed;
	bool hung;
	bool arrested;
	bool rebounded;
	float front; // the chassis' front past the step's face at the end
	float settle;
	float rebound; // the fastest back off the step
	float rolled_back;
	float rollback; // the furthest a rebound at MAX_REBOUND may roll back
}

fn Ending ending(rig::Rig* rig, mass::Box[] boxes, harness::Sample[] trace, int step_hz, Step* step, float approach)
{
	assert(motion::reaches_at_least(trace, step_hz, SETTLE_SECONDS), "an ending is read from a run with a gap, or too short to settle in");
	harness::Sample* last = &trace[trace.len - 1];
	Ending end;
	bool all_on_top = true;
	bool none_on_top = true;
	bool hung = true;
	for (sz i = 0; i < rig::CORNERS; i++)
	{
		physics::Vec3 hub = last.bodies[i].p;
		float top = step.height() + UP_ON * theory::tyre_radius(rig);
		end.on_top[i] = hub.y > top && math::abs(hub.x - step.centre.x) < step.half.x && math::abs(hub.z - step.centre.z) < step.half.z;
		all_on_top = all_on_top && end.on_top[i];
		none_on_top = none_on_top && !end.on_top[i];
		hung = hung && (theory::corner_at(rig, i).wheel.steered ? end.on_top[i] : (hub.z < step.face() && !end.on_top[i]));
	}
	end.front = motion::chassis_front(boxes, last) - step.face();
	bool facing = math::abs(motion::degrees(motion::heading(last))) < HEADING_TOLERANCE;
	end.settle = settle_speed(trace);
	end.rebound = peak_rebound(trace);
	end.rolled_back = peak_rollback(trace);
	end.rollback = theory::coast_distance(rig, MAX_REBOUND * approach);
	end.standing = end.settle < SETTLED_SPEED && facing && end.rebound <= MAX_REBOUND * approach && end.rolled_back <= end.rollback;
	end.climbed = all_on_top && end.standing;
	end.hung = hung && end.standing;
	end.arrested = none_on_top && end.front > -STAND_OFF && end.front < 0.1f && end.standing;
	end.rebounded = none_on_top && end.front < 0.1f && end.standing;
	return end;
}
