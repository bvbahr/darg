// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// A target is a kinematic body that follows its path: after every step it stands where `target::pose_at` puts it at that
// tick, evaluated here from the course's own record of the path and the tuning's rate, and what it meets is moved. A
// target that does not collide moves exactly as one that does, and meets nothing. The poses the simulation records are
// the bodies' own, and a frame between two steps is the pose between them.
module darg::tests::course_world_target_tests;

import darg::physics;
import darg::sim::command;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::target;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::sim_scene;
import std::math;
import std::math::quaternion;

// The body is where the path puts it within a millimetre and a quarter of a degree.
const float POSITION_TOLERANCE = 0.001f;
const float TURN_TOLERANCE = 0.004f;

struct Scene
{
	course::Course course;
	sim::Sim sim;
	tuning::Tuning tuning;
}

fn void Scene.open(&self, fixtures::CourseTexts texts)
{
	fixtures::read_course(texts, &self.course);
	// Both fixtures name their one start "start".
	self.tuning = sim_scene::game_tuning_at("start");
	self.sim = sim_scene::make(&self.tuning, &self.course);
}

fn void Scene.close(&self)
{
	self.sim.destroy();
	self.course.free();
}

// The angle between two rotations, whichever sign of the quaternion each is written with.
fn float angle_between(quaternion::Quat a, quaternion::Quat b)
{
	float dot = math::abs(a.v[0] * b.v[0] + a.v[1] * b.v[1] + a.v[2] * b.v[2] + a.v[3] * b.v[3]);
	return 2.0f * math::acos(math::min(dot, 1.0f));
}

fn bool same_bits(frame::Vec3 a, frame::Vec3 b) => bitcast(a.x, uint) == bitcast(b.x, uint) && bitcast(a.y, uint) == bitcast(b.y, uint) && bitcast(a.z, uint) == bitcast(b.z, uint);

// The fixture course with its mover's `collides` key set false, shown to have applied by the test that uses it.
fn fixtures::CourseTexts without_contact()
{
	return fixtures::fixture_course_texts().mutated("ground.json", "\"mode\": \"pingpong\"", "\"collides\": false, \"mode\": \"pingpong\"");
}

fn void the_target_follows_its_path_through_the_turns() @test
{
	Scene scene;
	scene.open(fixtures::turns_course_texts());
	defer scene.close();
	target::Path* path = &scene.course.targets[0].path;
	int hz = scene.tuning.step_hz;
	int steps = 14 * hz;
	float worst_position = 0.0f;
	float worst_turn = 0.0f;
	float turned = 0.0f;
	pose::Transform last = target::pose_at(path, 0, hz);
	for (int i = 1; i <= steps; i++)
	{
		scene.sim.step(command::IDLE);
		pose::Transform wanted = target::pose_at(path, i, hz);
		pose::Transform actual = scene.sim.course.targets[0].solid.transform();
		worst_position = math::max(worst_position, (actual.position - wanted.position).length());
		worst_turn = math::max(worst_turn, angle_between(actual.rotation, wanted.rotation));
		turned = math::max(turned, angle_between(wanted.rotation, last.rotation));
		last = wanted;
	}
	assert(worst_position < POSITION_TOLERANCE, "the target was %g m from its path", worst_position);
	assert(worst_turn < TURN_TOLERANCE, "the target was %g rad from its path's heading", worst_turn);
	pose::Transform start = target::pose_at(path, 0, hz);
	pose::Transform end = target::pose_at(path, steps, hz);
	assert(angle_between(start.rotation, end.rotation) > 1.0f || (end.position - start.position).length() > 5.0f, "the run covered a turn or a leg, or this holds nothing");
}

fn void a_turned_path_is_followed_through_a_half_and_a_quarter_turn() @test
{
	// The turns fixture's path turns a quarter at its first corner and goes back the way it came, which is a half turn.
	Scene scene;
	scene.open(fixtures::turns_course_texts());
	defer scene.close();
	target::Path* path = &scene.course.targets[0].path;
	int hz = scene.tuning.step_hz;
	float most = 0.0f;
	float worst = 0.0f;
	for (int i = 1; i <= 30 * hz; i++)
	{
		scene.sim.step(command::IDLE);
		pose::Transform wanted = target::pose_at(path, i, hz);
		pose::Transform actual = scene.sim.course.targets[0].solid.transform();
		worst = math::max(worst, angle_between(actual.rotation, wanted.rotation));
		most = math::max(most, angle_between(wanted.rotation, target::pose_at(path, 0, hz).rotation));
	}
	assert(most > math::PI / 2.0f - 0.01f, "the path turned %g rad away from its first heading, under a quarter turn", most);
	assert(worst < TURN_TOLERANCE, "the body's heading was %g rad off its path's", worst);
}

fn void the_recorded_poses_are_the_bodies() @test
{
	Scene scene;
	scene.open(fixtures::turns_course_texts());
	defer scene.close();
	sim::Sim* sim = &scene.sim;
	pose::Pose* recorded = &sim.course.targets[0].pose;
	assert(angle_between(
		recorded.previous.rotation,
		recorded.current.rotation
	) == 0.0f && same_bits(recorded.previous.position, recorded.current.position), "before a step the previous pose is the current");
	for (int i = 0; i < 40; i++)
	{
		pose::Transform before = sim.course.targets[0].solid.transform();
		sim.step(command::IDLE);
		pose::Transform after = sim.course.targets[0].solid.transform();
		assert(same_bits(recorded.previous.position, before.position), "step %d: the previous pose is not where the body was", i);
		assert(same_bits(recorded.current.position, after.position), "step %d: the current pose is not where the body is", i);
	}
	// The stand-in's records are the body's too.
	pose::Transform body = sim.stand_in_solid.transform();
	assert(same_bits(sim.body.current.position, body.position));
}

fn void a_cube_in_the_way_is_struck() @test
{
	Scene scene;
	scene.open(fixtures::fixture_course_texts());
	defer scene.close();
	BodyId cube = cube_on_the_mover_path(&scene.sim);
	float start = physics::body_get_position(cube).z;
	for (int i = 0; i < 3 * scene.tuning.step_hz; i++) scene.sim.step(command::IDLE);
	float moved = physics::body_get_position(cube).z - start;
	assert(moved > 1.0f, "the struck cube moved %g m", moved);
}

fn void a_target_that_does_not_collide_moves_alike_and_strikes_nothing() @test
{
	Scene solid;
	solid.open(fixtures::fixture_course_texts());
	defer solid.close();
	Scene ghost;
	ghost.open(without_contact());
	defer ghost.close();
	assert(!ghost.course.targets[0].collides && solid.course.targets[0].collides, "the mutation applied");
	BodyId cube = cube_on_the_mover_path(&ghost.sim);
	float start = physics::body_get_position(cube).z;
	target::Path* path = &ghost.course.targets[0].path;
	int hz = ghost.tuning.step_hz;
	for (int i = 1; i <= 3 * hz; i++)
	{
		ghost.sim.step(command::IDLE);
		solid.sim.step(command::IDLE);
		pose::Transform a = ghost.sim.course.targets[0].solid.transform();
		pose::Transform b = target::pose_at(path, i, hz);
		assert((a.position - b.position).length() < POSITION_TOLERANCE, "step %d: the target that does not collide is off its path", i);
	}
	float moved = math::abs(physics::body_get_position(cube).z - start);
	assert(moved < 0.01f, "the cube moved %g m under a target that does not collide", moved);
}

// A cube at rest on the slab in the mover's way, where it passes within a second and a half.
fn BodyId cube_on_the_mover_path(sim::Sim* sim)
{
	return sim_scene::drop_cube(sim.world, { -12.0f, 0.101f, -4.0f }, { 0.0f, 0.0f, 0.0f });
}

fn void two_simulations_stepped_alike_agree_bit_for_bit() @test
{
	Scene a;
	a.open(fixtures::fixture_course_texts());
	defer a.close();
	Scene b;
	b.open(fixtures::fixture_course_texts());
	defer b.close();
	BodyId cube_a = cube_on_the_mover_path(&a.sim);
	BodyId cube_b = cube_on_the_mover_path(&b.sim);
	for (int i = 0; i < 3 * a.tuning.step_hz; i++)
	{
		a.sim.step({ .throttle = 0.5f });
		b.sim.step({ .throttle = 0.5f });
	}
	frame::Vec3 at_a = { physics::body_get_position(cube_a).x, physics::body_get_position(cube_a).y, physics::body_get_position(cube_a).z };
	frame::Vec3 at_b = { physics::body_get_position(cube_b).x, physics::body_get_position(cube_b).y, physics::body_get_position(cube_b).z };
	assert(same_bits(at_a, at_b), "two runs of the same course put the struck cube in two places");
	assert(same_bits(a.sim.course.targets[0].pose.current.position, b.sim.course.targets[0].pose.current.position));
	assert(at_a.z > -4.0f + 1.0f, "the cube was struck, or the agreement holds nothing");
}

fn void a_frame_between_two_steps_is_between_their_poses() @test
{
	pose::Pose pose = {
		.previous = { .position = { 0.0f, 0.0f, 0.0f }, .rotation = target::heading_rotation(0.0) },
		.current = { .position = { 2.0f, 4.0f, -6.0f }, .rotation = target::heading_rotation(1.0) },
	};
	pose::Transform start = pose.between(0.0f);
	pose::Transform middle = pose.between(0.5f);
	pose::Transform end = pose.between(1.0f);
	assert(same_bits(start.position, pose.previous.position) && angle_between(start.rotation, pose.previous.rotation) == 0.0f, "alpha 0 is the previous pose");
	assert(same_bits(end.position, pose.current.position) && angle_between(end.rotation, pose.current.rotation) == 0.0f, "alpha 1 is the current pose");
	assert((middle.position - (frame::Vec3) { 1.0f, 2.0f, -3.0f }).length() < 0.00001f, "alpha 0.5 is half way");
	assert(math::abs(angle_between(middle.rotation, pose.previous.rotation) - 0.5f) < 0.0001f, "half of a turn of 1 radian is 0.5, not %g", angle_between(middle.rotation, pose.previous.rotation));
}

// The same rotation written as a quaternion and as its negative is one rotation: a frame between turns the short way.
fn void a_frame_between_turns_the_short_way_across_a_sign_change() @test
{
	// Before: 170 degrees about up. After: -170, written with the sign that makes its scalar part negative, which is the
	// long way round by the quaternion's dot product (about 340 degrees), and the short way by 20.
	quaternion::Quat before = target::heading_rotation(math::deg_to_rad(170.0));
	quaternion::Quat after = target::heading_rotation(math::deg_to_rad(-170.0));
	after = { .v = { -after.v[0], -after.v[1], -after.v[2], -after.v[3] } };
	pose::Pose pose = {
		.previous = { .position = { 0.0f, 0.0f, 0.0f }, .rotation = before },
		.current = { .position = { 0.0f, 0.0f, 0.0f }, .rotation = after },
	};
	pose::Transform middle = pose.between(0.5f);
	float expected = math::deg_to_rad(10.0f);
	assert(math::abs(angle_between(middle.rotation, before) - expected) < 0.001f, "half way is %g rad from the start, not %g", angle_between(middle.rotation, before), expected);
	assert(math::abs(angle_between(middle.rotation, after) - expected) < 0.001f, "half way is %g rad from the end, not %g", angle_between(middle.rotation, after), expected);
}
