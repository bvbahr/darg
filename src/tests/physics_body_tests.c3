// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// The body calls the course needs: a name to find a body by, its type, the body a shape belongs to, a kinematic body
// moved to a target each step, and a body kept awake. A target is a velocity that reaches the pose after one step, so
// the body is held to the pose it was told to reach and not to anything it reports of itself.
module darg::tests::physics_body_tests;

import darg::physics;
import darg::sim::world;
import darg::tests::physics_scene;
import darg::tests::physics_step;
import std::math;

alias Vec3 = physics::Vec3;
alias Quat = physics::Quat;

const float TOLERANCE = 1e-3f;
const float QUARTER_TURN_STEP = 0.1f;
const float STEP_DISTANCE = 0.01f;
const int TARGET_STEPS = 20;
const float REST_SECONDS = 3.0f;

fn float yaw_part(float turn) => math::sin(turn * 0.5f);

fn float yaw_whole(float turn) => math::cos(turn * 0.5f);

fn void a_body_keeps_the_name_it_is_given() @test
{
	WorldId world = physics_step::game_world();
	Box box = physics_scene::add_box(world, BodyType.STATIC, { 0.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	assert(physics::body_get_name(box.body).len() == 0, "a body no one named is called '%s'", physics::body_get_name(box.body));

	// Box3D copies the name: the buffer it was given is changed after.
	char[16] buffer = "ramp_a\0";
	physics::body_set_name(box.body, (ZString)&buffer);
	buffer[0] = 'X';
	assert(physics::body_get_name(box.body).str_view() == "ramp_a", "the body is called '%s'", physics::body_get_name(box.body));
	physics::destroy_world(world);
}

fn void a_body_reports_its_type() @test
{
	WorldId world = physics_step::game_world();
	Box ground = physics_scene::add_box(world, BodyType.STATIC, { 0.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	Box target = physics_scene::add_box(world, BodyType.KINEMATIC, { 5.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	Box prop = physics_scene::add_box(world, BodyType.DYNAMIC, { 10.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	assert(physics::body_get_type(ground.body) == BodyType.STATIC, "the ground is not static");
	assert(physics::body_get_type(target.body) == BodyType.KINEMATIC, "the target is not kinematic");
	assert(physics::body_get_type(prop.body) == BodyType.DYNAMIC, "the prop is not dynamic");
	physics::destroy_world(world);
}

fn void a_shape_reports_the_body_it_is_on() @test
{
	WorldId world = physics_step::game_world();
	Box one = physics_scene::add_box(world, BodyType.STATIC, { 0.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	Box other = physics_scene::add_box(world, BodyType.STATIC, { 5.0f, 0.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	assert(physics_scene::same_body(physics::shape_get_body(one.shape), one.body), "the first shape reports another body");
	assert(physics_scene::same_body(physics::shape_get_body(other.shape), other.body), "the second shape reports another body");
	assert(!physics_scene::same_body(physics::shape_get_body(one.shape), other.body), "two shapes report one body");
	physics::destroy_world(world);
}

fn void a_kinematic_body_reaches_the_pose_it_is_aimed_at_each_step() @test
{
	WorldId world = physics_step::game_world();
	Box target = physics_scene::add_box(world, BodyType.KINEMATIC, { 0.0f, 1.0f, 0.0f }, { 1.0f, 1.0f, 1.0f });
	world::Settings game = physics_step::game_settings();
	float time_step = 1.0f / game.step_hz;
	for (int i = 1; i <= TARGET_STEPS; i++)
	{
		float turn = QUARTER_TURN_STEP * i;
		Transform pose = { { STEP_DISTANCE * i, 1.0f, 0.0f }, { { 0.0f, yaw_part(turn), 0.0f }, yaw_whole(turn) } };
		physics::body_set_target_transform(target.body, pose, time_step, true);
		world::step(world, &game);
		Transform reached = physics::body_get_transform(target.body);
		assert(math::abs(
			reached.p.x - pose.p.x
		) < TOLERANCE && math::abs(reached.p.y - pose.p.y) < TOLERANCE, "step %d: the body is at (%f, %f), aimed at (%f, %f)", i, reached.p.x, reached.p.y, pose.p.x, pose.p.y);
		assert(math::abs(
			reached.q.v.y - pose.q.v.y
		) < TOLERANCE && math::abs(reached.q.s - pose.q.s) < TOLERANCE, "step %d: the body's turn is (%f, %f), aimed at (%f, %f)", i, reached.q.v.y, reached.q.s, pose.q.v.y, pose.q.s);
	}
	physics::destroy_world(world);
}

fn void a_body_with_sleep_off_stays_awake_where_one_with_it_on_falls_asleep() @test
{
	WorldId world = physics_step::game_world();
	Box ground = physics_scene::add_box(world, BodyType.STATIC, { 0.0f, -1.0f, 0.0f }, { 20.0f, 1.0f, 20.0f });
	Box sleeper = physics_scene::add_box(world, BodyType.DYNAMIC, { -3.0f, 0.5f, 0.0f }, { 0.5f, 0.5f, 0.5f });
	Box wakeful = physics_scene::add_box(world, BodyType.DYNAMIC, { 3.0f, 0.5f, 0.0f }, { 0.5f, 0.5f, 0.5f });
	physics::body_enable_sleep(wakeful.body, false);
	assert(physics::body_is_awake(wakeful.body), "turning sleep off left the body asleep");

	physics_step::run_for(world, REST_SECONDS);
	assert(!physics::body_is_awake(sleeper.body), "a box at rest for %f s is still awake", REST_SECONDS);
	assert(physics::body_is_awake(wakeful.body), "a box with sleep off fell asleep");

	// Sleep turned back on lets it sleep, as the world's own setting does.
	physics::body_enable_sleep(wakeful.body, true);
	physics_step::run_for(world, REST_SECONDS);
	assert(!physics::body_is_awake(wakeful.body), "a box with sleep on again is still awake");
	physics::destroy_world(world);
}
