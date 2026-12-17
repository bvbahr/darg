// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A drive written as commands held from one time to the next, and a car lifted where it stands: what a scenario that changes
// its command with the clock, or starts a fall from a pose it has already reached, needs (Goose's scenario.goose, `Key`,
// `run` and `lift`).
module darg::box_car::keyed;

import darg::box_car::driver;
import darg::box_car::harness;
import darg::box_car::maths;
import darg::box_car::spec;
import darg::physics;
import darg::sim::command;
import std::collections::list;

// The command asked from `at` seconds until the next key.
struct Key
{
	float at;
	command::Command asked;
}

// What is held at `seconds`: the last key at or before it, and none held before the first.
fn command::Command held_at(Key[] keys, float seconds)
{
	command::Command held;
	foreach (key : keys)
	{
		if (key.at <= seconds) held = key.asked;
	}
	return held;
}

// The steps that make `seconds` at `step_hz`, counted as Goose does, over the step's own length rounded to a float.
fn int steps_in(float seconds, int step_hz)
{
	float step = 1.0f / (float)step_hz;
	return (int)(seconds / step + 0.5f);
}

// The starting state, then one sample after each of the steps that make `seconds`, each under what the keys hold at the time
// the step starts. The samples are in the temporary allocator.
fn List{harness::Sample} run(harness::Scenario* scenario, Key[] keys, float seconds, float drive_torque = driver::STEADY_TORQUE)
{
	List{harness::Sample} trace;
	trace.tinit();
	trace.push(scenario.sample());
	int steps = steps_in(seconds, scenario.config.world.step_hz);
	for (int i = 0; i < steps; i++)
	{
		float now = harness::time_of(scenario.tick, scenario.config.world.step_hz);
		trace.push(scenario.step(driver::commands(&scenario.rig.spec, held_at(keys, now), drive_torque)));
	}
	return trace;
}

// Lifts the whole car straight up by `height` and holds it still there, as a fall starts: the chassis and every wheel's body
// move up and have no velocity.
fn void lift(harness::Scenario* scenario, float height)
{
	BodyId[1 + spec::WHEELS] bodies;
	bodies[0] = scenario.car.chassis;
	foreach (i, &wheel : scenario.car.wheels) bodies[1 + i] = wheel.body;
	foreach (body : bodies)
	{
		Transform at = physics::body_get_transform(body);
		physics::body_set_transform(body, { at.p.x, at.p.y + height, at.p.z }, at.q);
		physics::body_set_linear_velocity(body, maths::plain({ 0.0f, 0.0f, 0.0f }));
		physics::body_set_angular_velocity(body, maths::plain({ 0.0f, 0.0f, 0.0f }));
	}
}
