// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The simulation driven by scripted commands alone: no window, no device, no frame clock, and no file. The tests reach
// the game's step through Sim.step, the one entry the game steps by, with the game's shipped tuning
// (fixtures::read_game_tuning) over the shipped course, and derive every count from its step_hz; only the test of the
// rate's configurability takes the fixture's other rate and the fixture course. The stand-in is a body of the world, so
// it rests on the course at the start the tuning names.
module darg::tests::sim_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;

// The body lands from its spawn height; a centimetre is still "put".
const float SETTLE_TOLERANCE = 0.01f;
// A push along one axis may bleed this fraction of its travel into the other.
const float CROSS_AXIS_SHARE = 0.01f;

// A simulation of the shipped course, and the course it was built from.
struct Scene
{
	course::Course course;
	sim::Sim sim;
}

fn void Scene.open(&self, tuning::Tuning* tuning)
{
	sim_scene::load_shipped(&self.course);
	self.sim = sim_scene::make(tuning, &self.course);
}

fn void Scene.close(&self)
{
	self.sim.destroy();
	self.course.free();
}

// Where the tuning's start puts the stand-in on the ground, from the course's own record of it.
fn frame::Vec3 start_of(Scene* scene, tuning::Tuning* tuning) => scene.course.starts[(sz)scene.course.start_named(tuning.vehicle.start.str())!!].position;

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
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	run(&scene.sim, command::IDLE, 2 * tuning.step_hz);
	assert(scene.sim.tick == (long)(2 * tuning.step_hz), "two seconds of steps are 2 * step_hz ticks");
	assert(scene.sim.elapsed() == 2.0, "two seconds of steps elapse exactly two seconds, got %g", scene.sim.elapsed());
}

// The rate is configuration: the fixture's rate is not the game's, and the step follows whichever the tuning holds.
fn void the_step_takes_its_rate_from_the_tuning_alone() @test
{
	tuning::Tuning game = fixtures::read_game_tuning();
	tuning::Tuning other = fixtures::read_tuning();
	assert(other.step_hz != game.step_hz, "the fixture's rate differs from the game's, or this test proves nothing");
	course::Course shipped;
	defer shipped.free();
	sim_scene::load_shipped(&shipped);
	course::Course fixture;
	defer fixture.free();
	fixtures::read_course(fixtures::fixture_course_texts(), &fixture);
	foreach (i, tuning : (tuning::Tuning[]) { game, other })
	{
		sim::Sim sim = sim_scene::make(&tuning, i == 0 ? &shipped : &fixture);
		defer sim.destroy();
		run(&sim, command::IDLE, tuning.step_hz);
		assert(sim.elapsed() == 1.0, "step_hz steps at %d Hz are one second, got %g", tuning.step_hz, sim.elapsed());
		assert(sim.step_seconds() == 1.0 / tuning.step_hz);
	}
}

fn void an_idle_body_settles_on_its_start_and_stays_put() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, command::IDLE, 2 * tuning.step_hz);
	pose::Transform pose = scene.sim.body.current;
	assert(math::abs(pose.position.x - start.x) < SETTLE_TOLERANCE && math::abs(pose.position.z - start.z) < SETTLE_TOLERANCE, "an idle body does not slide");
	assert(math::abs(pose.position.y - (start.y + tuning.stand_in.half_extent)) < SETTLE_TOLERANCE, "an idle body rests on the ground, at %g", pose.position.y);
	assert(scene.sim.speed() < SETTLE_TOLERANCE, "an idle body is still");
}

fn void throttle_pushes_forward() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, { .throttle = 1.0f }, tuning.step_hz);
	frame::Vec3 moved = scene.sim.body.current.position - start;
	assert(moved.z > 0.1f, "full throttle moves the body forward, along +z");
	assert(math::abs(moved.x) < CROSS_AXIS_SHARE * math::abs(moved.z), "full throttle does not move it sideways");
	assert(scene.sim.speed() > 0.0f);
}

fn void steer_pushes_right() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	run(&scene.sim, { .steer = 1.0f }, tuning.step_hz);
	assert(scene.sim.body.current.position.x - start.x < -0.1f, "full steer moves the body right, along -x");
}

fn void the_brake_slows_a_moving_body() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene coasting;
	coasting.open(&tuning);
	defer coasting.close();
	Scene braking;
	braking.open(&tuning);
	defer braking.close();
	run(&coasting.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&braking.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&coasting.sim, command::IDLE, tuning.step_hz / 4);
	run(&braking.sim, { .brake = 1.0f }, tuning.step_hz / 4);
	assert(braking.sim.speed() < coasting.sim.speed(), "the brake slows it more than coasting");
}

// The brake alone brings a moving body to rest, and does not push it back.
fn void the_brake_stops_a_moving_body_without_reversing_it() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	run(&scene.sim, { .throttle = 1.0f }, tuning.step_hz);
	float speed = scene.sim.speed();
	assert(speed > 1.0f, "the body is moving, or the stop proves nothing");
	// From `speed` at the tuning's brake, the time to stop; twice that is far more than enough.
	int steps = (int)(2.0f * speed / tuning.stand_in.brake * tuning.step_hz) + 1;
	for (int i = 0; i < steps; i++)
	{
		scene.sim.step({ .brake = 1.0f });
		assert(scene.sim.body.current.position.z >= scene.sim.body.previous.position.z - 0.0001f, "the brake pushed the body backwards at step %d", i);
	}
	float z_when_slow = scene.sim.body.current.position.z;
	assert(scene.sim.speed() < SETTLE_TOLERANCE, "the brake left the body at %g m/s", scene.sim.speed());
	run(&scene.sim, { .brake = 1.0f }, tuning.step_hz / 4);
	assert(math::abs(scene.sim.body.current.position.z - z_when_slow) < SETTLE_TOLERANCE, "a stopped body crept under the brake");
}

// The stand-in's numbers are the tuning's: a body that pushes twice as hard goes further in the same time.
fn void the_stand_in_follows_its_tuning() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	tuning::Tuning stronger = tuning;
	stronger.stand_in.push = 2.0f * tuning.stand_in.push;
	Scene base;
	base.open(&tuning);
	defer base.close();
	Scene strong;
	strong.open(&stronger);
	defer strong.close();
	run(&base.sim, { .throttle = 1.0f }, tuning.step_hz);
	run(&strong.sim, { .throttle = 1.0f }, tuning.step_hz);
	assert(strong.sim.body.current.position.z > base.sim.body.current.position.z, "a stronger push goes further");

	tuning::Tuning taller = tuning;
	taller.stand_in.half_extent = 2.0f * tuning.stand_in.half_extent;
	taller.stand_in.spawn_height = taller.stand_in.half_extent + 1.0f;
	Scene tall;
	tall.open(&taller);
	defer tall.close();
	frame::Vec3 start = start_of(&tall, &taller);
	run(&tall.sim, command::IDLE, 2 * tuning.step_hz);
	assert(math::abs(tall.sim.body.current.position.y - (start.y + taller.stand_in.half_extent)) < SETTLE_TOLERANCE, "it rests on the ground by its own extent");
}

// The boundary defends the simulation: a bound lies in the command's range, not in the caller.
fn void out_of_range_commands_are_clamped() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene full;
	full.open(&tuning);
	defer full.close();
	Scene over;
	over.open(&tuning);
	defer over.close();
	run(&full.sim, { .throttle = 1.0f, .steer = 1.0f }, tuning.step_hz);
	run(&over.sim, { .throttle = 50.0f, .brake = -3.0f, .steer = 9.0f }, tuning.step_hz);
	assert(same_pose(full.sim.body.current, over.sim.body.current), "a throttle of 50 is a throttle of 1");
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
	Scene free;
	free.open(&tuning);
	defer free.close();
	Scene held;
	held.open(&tuning);
	defer held.close();
	run(&free.sim, { .throttle = 1.0f, .steer = 0.5f }, tuning.step_hz);
	run(&held.sim, { .throttle = 1.0f, .steer = 0.5f, .handbrake = 1.0f }, tuning.step_hz);
	assert(same_pose(free.sim.body.current, held.sim.body.current), "a pulled handbrake moved the stand-in differently");
}

fn void the_same_commands_give_a_bit_identical_pose() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene a;
	a.open(&tuning);
	defer a.close();
	Scene b;
	b.open(&tuning);
	defer b.close();
	for (int i = 0; i < tuning.step_hz; i++)
	{
		command::Command command = { .throttle = i % 7 < 3 ? 1.0f : 0.0f, .brake = i % 11 == 0 ? 0.5f : 0.0f, .steer = 0.5f };
		a.sim.step(command);
		b.sim.step(command);
	}
	assert(same_pose(a.sim.body.current, b.sim.body.current), "two runs of the same commands end at the same pose");
	assert(same_pose(a.sim.body.previous, b.sim.body.previous));
	frame::Vec3 velocity_a = solid_velocity(&a.sim);
	frame::Vec3 velocity_b = solid_velocity(&b.sim);
	assert(same_bits(widened(velocity_a), widened(velocity_b)));
}

fn frame::Vec3 solid_velocity(sim::Sim* sim)
{
	physics::Vec3 velocity = physics::body_get_linear_velocity(sim.stand_in_solid.body);
	return { velocity.x, velocity.y, velocity.z };
}

fn void poses_follow_steps() @test
{
	tuning::Tuning tuning = fixtures::read_game_tuning();
	Scene scene;
	scene.open(&tuning);
	defer scene.close();
	frame::Vec3 start = start_of(&scene, &tuning);
	sim::Sim* sim = &scene.sim;
	assert(same_pose(sim.body.previous, sim.body.current), "before any step the previous and current poses are the spawn");
	assert(sim.body.current.position.y == start.y + tuning.stand_in.spawn_height);
	sim.step({ .throttle = 1.0f });
	float after_one = sim.body.current.position.z;
	sim.step({ .throttle = 1.0f });
	assert(sim.body.previous.position.z == after_one, "the previous pose is the pose before the latest step");
}
