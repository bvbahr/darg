// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock. The tests reach the game's
// step through Sim.step, the one entry the game steps by, with the game's shipped tuning (fixtures::read_game_tuning),
// and derive every count from its step_hz; only the test of the rate's configurability takes the fixture's other rate.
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

// Whether every component has the same bits. Vector `==` compares values, so +0 equals -0 there, and comparing the
// vector's memory would compare its padding too.
fn bool same_bits(float[<4>] a, float[<4>] b)
{
	for (usz i = 0; i < 4; i++)
	{
		if (bitcast(a[i], uint) != bitcast(b[i], uint)) return false;
	}
	return true;
}

fn float[<4>] widened(frame::Vec3 v) => { v.x, v.y, v.z, 0.0f };

fn bool same_pose(pose::Transform a, pose::Transform b) => same_bits(widened(a.position), widened(b.position)) && same_bits(a.rotation.v, b.rotation.v);

fn void bit_comparison_tells_signed_zeros_apart() @test
{
	float[<4>] zero = { 0.0f, 0.0f, 0.0f, 0.0f };
	float[<4>] negative = { 0.0f, -0.0f, 0.0f, 0.0f };
	assert(zero == negative, "the values are equal, which is why `==` cannot prove bit identity");
	assert(!same_bits(zero, negative), "the bits are not");
	assert(same_bits(negative, negative));
}

fn void whole_steps_give_exact_elapsed_time() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, command::IDLE, 2 * tuning.step_hz);
	assert(sim.tick == (long)(2 * tuning.step_hz), "two seconds of steps are 2 * step_hz ticks");
	assert(sim.elapsed() == 2.0, "two seconds of steps elapse exactly two seconds, got %g", sim.elapsed());
}

// The rate is configuration: the fixture's rate is not the game's, and the step follows whichever the tuning holds.
fn void the_step_takes_its_rate_from_the_tuning_alone() @test
{
	tuning::Tuning game = fixtures::read_game_tuning();
	tuning::Tuning other = fixtures::read_tuning();
	assert(other.step_hz != game.step_hz, "the fixture's rate differs from the game's, or this test proves nothing");
	foreach (tuning : (tuning::Tuning[]) { game, other })
	{
		sim::Sim sim = fresh(&tuning);
		run(&sim, command::IDLE, tuning.step_hz);
		assert(sim.elapsed() == 1.0, "step_hz steps at %d Hz are one second, got %g", tuning.step_hz, sim.elapsed());
		assert(sim.step_seconds() == 1.0 / tuning.step_hz);
	}
}

fn void an_idle_body_settles_and_stays_put() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, command::IDLE, 2 * tuning.step_hz);
	pose::Transform pose = sim.body.current;
	assert(math::abs(pose.position.x) < SETTLE_TOLERANCE && math::abs(pose.position.z) < SETTLE_TOLERANCE, "an idle body does not slide");
	assert(math::abs(pose.position.y - tuning.stand_in.half_extent) < SETTLE_TOLERANCE, "an idle body rests on the ground, at %g", pose.position.y);
}

fn void throttle_pushes_forward() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, { .throttle = 1.0f }, tuning.step_hz);
	frame::Vec3 position = sim.body.current.position;
	assert(position.z > 0.1f, "full throttle moves the body forward, along +z");
	assert(math::abs(position.x) < CROSS_AXIS_SHARE * math::abs(position.z), "full throttle does not move it sideways");
	assert(sim.speed() > 0.0f);
}

fn void steer_pushes_right() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim sim = fresh(&tuning);
	run(&sim, { .steer = 1.0f }, tuning.step_hz);
	assert(sim.body.current.position.x < -0.1f, "full steer moves the body right, along -x");
}

fn void the_brake_slows_a_moving_body() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim coasting = fresh(&tuning);
	sim::Sim braking = fresh(&tuning);
	run(&coasting, { .throttle = 1.0f }, tuning.step_hz);
	run(&braking, { .throttle = 1.0f }, tuning.step_hz);
	run(&coasting, command::IDLE, tuning.step_hz / 4);
	run(&braking, { .brake = 1.0f }, tuning.step_hz / 4);
	assert(braking.speed() < coasting.speed(), "the brake slows it more than coasting");
}

// The stand-in's numbers are the tuning's: a body that pushes twice as hard goes further in the same time.
fn void the_stand_in_follows_its_tuning() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	tuning::Tuning stronger = tuning;
	stronger.stand_in.push = 2.0f * tuning.stand_in.push;
	sim::Sim base = fresh(&tuning);
	sim::Sim strong = fresh(&stronger);
	run(&base, { .throttle = 1.0f }, tuning.step_hz);
	run(&strong, { .throttle = 1.0f }, tuning.step_hz);
	assert(strong.body.current.position.z > base.body.current.position.z, "a stronger push goes further");

	tuning::Tuning taller = tuning;
	taller.stand_in.half_extent = 2.0f * tuning.stand_in.half_extent;
	taller.stand_in.spawn_height = taller.stand_in.half_extent + 1.0f;
	sim::Sim tall = fresh(&taller);
	run(&tall, command::IDLE, 2 * tuning.step_hz);
	assert(math::abs(tall.body.current.position.y - taller.stand_in.half_extent) < SETTLE_TOLERANCE, "it rests on the ground by its own extent");
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn void out_of_range_commands_are_clamped() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim full = fresh(&tuning);
	sim::Sim over = fresh(&tuning);
	run(&full, { .throttle = 1.0f, .steer = 1.0f }, tuning.step_hz);
	run(&over, { .throttle = 50.0f, .brake = -3.0f, .steer = 9.0f }, tuning.step_hz);
	assert(same_pose(full.body.current, over.body.current), "a throttle of 50 is a throttle of 1");
}

fn void the_handbrake_is_a_lever_from_released_to_pulled() @test
{
	command::Command pulled = { .handbrake = 1.0f };
	assert(command::IDLE.handbrake == 0.0f, "the idle command leaves the handbrake released");
	assert((command::Command) { .throttle = 1.0f }.handbrake == 0.0f, "a command that leaves the handbrake out leaves it released");
	assert(pulled.clamped().handbrake == 1.0f, "a fully pulled lever is kept");
	assert((command::Command) { .handbrake = 0.4f }.clamped().handbrake == 0.4f, "a lever part way is kept");
	assert((command::Command) { .handbrake = 7.0f }.clamped().handbrake == 1.0f, "a lever beyond 1 is 1");
	assert((command::Command) { .handbrake = -2.0f }.clamped().handbrake == 0.0f, "a lever below 0 is 0");
}

// The stand-in has no handbrake, so pulling it changes nothing of what it does.
fn void the_stand_in_ignores_the_handbrake() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim free = fresh(&tuning);
	sim::Sim held = fresh(&tuning);
	run(&free, { .throttle = 1.0f, .steer = 0.5f }, tuning.step_hz);
	run(&held, { .throttle = 1.0f, .steer = 0.5f, .handbrake = 1.0f }, tuning.step_hz);
	assert(same_pose(free.body.current, held.body.current), "a pulled handbrake moved the stand-in differently");
}

fn void the_same_commands_give_a_bit_identical_pose() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim a = fresh(&tuning);
	sim::Sim b = fresh(&tuning);
	for (int i = 0; i < tuning.step_hz; i++)
	{
		command::Command command = { .throttle = i % 7 < 3 ? 1.0f : 0.0f, .brake = i % 11 == 0 ? 0.5f : 0.0f, .steer = 0.5f };
		a.step(command);
		b.step(command);
	}
	assert(same_pose(a.body.current, b.body.current), "two runs of the same commands end at the same pose");
	assert(same_pose(a.body.previous, b.body.previous));
	assert(same_bits(widened(a.velocity), widened(b.velocity)));
}

fn void poses_follow_steps() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	sim::Sim sim = fresh(&tuning);
	assert(same_pose(sim.body.previous, sim.body.current), "before any step the previous and current poses are the spawn");
	assert(sim.body.current.position.y == tuning.stand_in.spawn_height);
	sim.step({ .throttle = 1.0f });
	float after_one = sim.body.current.position.z;
	sim.step({ .throttle = 1.0f });
	assert(sim.body.previous.position.z == after_one, "the previous pose is the pose before the latest step");
}
