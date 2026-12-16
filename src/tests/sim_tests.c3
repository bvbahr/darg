// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock. The tests reach the game's
// step through Sim.step, the one entry the game steps by, and take its rate from the tuning they load.
module darg::tests::sim_tests;

import darg::sim::command;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import std::math;

// The body lands from its spawn height; a centimetre is still "put".
const float SETTLE_TOLERANCE = 0.01f;
// A push along one axis may bleed this fraction of its travel into the other.
const float CROSS_AXIS_SHARE = 0.01f;

fn sim::Sim fresh(tuning::Tuning* tuning) => sim::create(tuning);

fn void run(sim::Sim* sim, command::Command command, int steps)
{
	for (int i = 0; i < steps; i++) sim.step(command);
}

fn void whole_steps_give_exact_elapsed_time() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, command::IDLE, 2 * tuning.step_hz);
	assert(sim.tick == (long)(2 * tuning.step_hz), "two seconds of steps are 2 * step_hz ticks");
	assert(sim.elapsed() == 2.0, "two seconds of steps elapse exactly two seconds, got %g", sim.elapsed());
}

fn void the_step_takes_its_rate_from_the_tuning_alone() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	tuning.step_hz = 240;
	sim::Sim sim = fresh(&tuning);
	run(&sim, command::IDLE, 240);
	assert(sim.elapsed() == 1.0, "240 steps at 240 Hz are one second, got %g", sim.elapsed());
	assert(sim.step_seconds() == 1.0 / 240.0);
}

fn void an_idle_body_settles_and_stays_put() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, command::IDLE, 2 * tuning.step_hz);
	pose::Transform pose = sim.body.current;
	assert(math::abs(pose.position.x) < SETTLE_TOLERANCE && math::abs(pose.position.z) < SETTLE_TOLERANCE, "an idle body does not slide");
	assert(math::abs(pose.position.y - sim::HALF_EXTENT) < SETTLE_TOLERANCE, "an idle body rests on the ground, at %g", pose.position.y);
}

fn void throttle_pushes_forward() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, { .throttle = 1.0f }, tuning.step_hz);
	frame::Vec3 position = sim.body.current.position;
	assert(position.z > 0.1f, "full throttle moves the body forward, along +z");
	assert(math::abs(position.x) < CROSS_AXIS_SHARE * math::abs(position.z), "full throttle does not move it sideways");
	assert(sim.speed() > 0.0f);
}

fn void steer_pushes_right() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, { .steer = 1.0f }, tuning.step_hz);
	assert(sim.body.current.position.x < -0.1f, "full steer moves the body right, along -x");
}

fn void the_brake_slows_a_moving_body() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim coasting = fresh(&tuning);
	sim::Sim braking = fresh(&tuning);
	run(&coasting, { .throttle = 1.0f }, tuning.step_hz);
	run(&braking, { .throttle = 1.0f }, tuning.step_hz);
	run(&coasting, command::IDLE, tuning.step_hz / 4);
	run(&braking, { .brake = 1.0f }, tuning.step_hz / 4);
	assert(braking.speed() < coasting.speed(), "the brake slows it more than coasting");
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn void out_of_range_commands_are_clamped() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim full = fresh(&tuning);
	sim::Sim over = fresh(&tuning);
	run(&full, { .throttle = 1.0f, .steer = 1.0f }, tuning.step_hz);
	run(&over, { .throttle = 50.0f, .brake = -3.0f, .steer = 9.0f }, tuning.step_hz);
	assert(full.body.current.position == over.body.current.position, "a throttle of 50 is a throttle of 1");
}

fn void the_same_commands_give_a_bit_identical_pose() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim a = fresh(&tuning);
	sim::Sim b = fresh(&tuning);
	for (int i = 0; i < tuning.step_hz; i++)
	{
		command::Command command = { .throttle = i % 7 < 3 ? 1.0f : 0.0f, .brake = i % 11 == 0 ? 0.5f : 0.0f, .steer = 0.5f };
		a.step(command);
		b.step(command);
	}
	assert(a.body.current.position == b.body.current.position && a.body.current.rotation.v == b.body.current.rotation.v,
		"two runs of the same commands end at the same pose");
	assert(a.body.previous.position == b.body.previous.position && a.body.previous.rotation.v == b.body.previous.rotation.v);
	assert(a.velocity == b.velocity);
}

fn void poses_follow_steps() @test
{
	tuning::Tuning tuning = fixtures::read_tuning();
	sim::Sim sim = fresh(&tuning);
	assert(sim.body.previous.position == sim.body.current.position, "before any step the previous and current poses are the spawn");
	assert(sim.body.current.position.y == sim::SPAWN_HEIGHT);
	sim.step({ .throttle = 1.0f });
	float after_one = sim.body.current.position.z;
	sim.step({ .throttle = 1.0f });
	assert(sim.body.previous.position.z == after_one, "the previous pose is the pose before the latest step");
}
