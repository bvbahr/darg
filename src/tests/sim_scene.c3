// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How the simulation tests make a simulation: through `sim::create`, the one entry the game builds by, of a course the
// test loaded and owns, with the 4x4 of the pinned sources (pinned_car.c3). A test frees the simulation with `destroy`
// before its course.
module darg::tests::sim_scene;

import darg::physics;
import darg::sim::content;
import darg::sim::course;
import darg::sim::frame;
import darg::sim::pose;
import darg::sim::sim;
import darg::sim::solid;
import darg::sim::tuning;
import darg::tests::fixtures;
import darg::tests::pinned_car;
import std::math;
import std::math::quaternion;

// The proving ground as shipped, loaded into `loaded`, which the test frees.
fn void load_shipped(course::Course* loaded) => fixtures::read_course(fixtures::shipped_course_texts(), loaded);

// The game's tuning with its vehicle on the start `start`, the one thing of the tuning that names the course.
fn tuning::Tuning game_tuning_at(String start)
{
	tuning::Tuning game = fixtures::read_game_tuning();
	game.vehicle.start = { .len = start.len };
	game.vehicle.start.chars[:start.len] = start[..];
	return game;
}

// A simulation of `course` under `tuning`, which must build; the test destroys it.
fn sim::Sim make(tuning::Tuning* tuning, course::Course* course)
{
	sim::Sim made;
	content::Refusal refusal;
	assert(sim::create(tuning, course, pinned_car::source(), &made, &refusal), "the simulation: %s", refusal.message());
	return made;
}

// A course loaded from texts, and a simulation of it standing on one of its starts.
struct Scene
{
	course::Course course;
	sim::Sim sim;
	tuning::Tuning tuning;
}

// Both fixture courses name their one start "start".
fn void Scene.open(&self, fixtures::CourseTexts texts, String start = "start")
{
	fixtures::read_course(texts, &self.course);
	self.tuning = game_tuning_at(start);
	self.sim = make(&self.tuning, &self.course);
}

fn void Scene.close(&self)
{
	self.sim.destroy();
	self.course.free();
}

// The fixture course with its mover's `collides` key set false, shown to have applied by the test that uses it: the
// mover runs its path and touches nothing.
fn fixtures::CourseTexts without_contact()
{
	return fixtures::fixture_course_texts().mutated("ground.json", "\"mode\": \"pingpong\"", "\"collides\": false, \"mode\": \"pingpong\"");
}

// The angle between two rotations, whichever sign of the quaternion each is written with.
fn float angle_between(quaternion::Quat a, quaternion::Quat b)
{
	float dot = math::abs(a.v[0] * b.v[0] + a.v[1] * b.v[1] + a.v[2] * b.v[2] + a.v[3] * b.v[3]);
	return 2.0f * math::acos(math::min(dot, 1.0f));
}

fn bool same_bits(frame::Vec3 a, frame::Vec3 b) => bitcast(a.x, uint) == bitcast(b.x, uint) && bitcast(a.y, uint) == bitcast(b.y, uint) && bitcast(a.z, uint) == bitcast(b.z, uint);

fn bool same_turn_bits(quaternion::Quat a, quaternion::Quat b)
{
	for (int i = 0; i < 4; i++)
	{
		if (bitcast(a.v[i], uint) != bitcast(b.v[i], uint)) return false;
	}
	return true;
}

// Position and rotation both, to the bit.
fn bool same_transform_bits(pose::Transform a, pose::Transform b) => same_bits(a.position, b.position) && same_turn_bits(a.rotation, b.rotation);

// A loose cube of friction 1.0 (the reference tyre of the friction rule), CUBE_HALF to a side's half, at `at`, moving at `velocity`.
const float CUBE_HALF = 0.1f;

fn physics::BodyId drop_cube(physics::WorldId world, frame::Vec3 at, frame::Vec3 velocity, ulong sees = solid::EVERYTHING) => drop_box(world, at, velocity, CUBE_HALF, CUBE_HALF, CUBE_HALF, sees);

// A box of the same friction and density with half-extents `hx`, `hy`, `hz`. A flat one slides where a cube would tip
// over on a surface of friction near 1. It collides with the categories in `sees`, all of them unless a test keeps its
// many bodies from meeting one another.
fn physics::BodyId drop_box(physics::WorldId world, frame::Vec3 at, frame::Vec3 velocity, float hx, float hy, float hz, ulong sees = solid::EVERYTHING)
{
	physics::BodyDef body_def = physics::default_body_def();
	body_def.body_type = physics::BodyType.DYNAMIC;
	body_def.position = solid::vec_to_box3d(at);
	body_def.linear_velocity = solid::vec_to_box3d(velocity);
	physics::BodyId body = physics::create_body(world, &body_def);
	physics::BoxHull box = physics::make_box_hull(hx, hy, hz);
	physics::ShapeDef shape_def = physics::default_shape_def();
	shape_def.density = 500.0f;
	shape_def.base_material.friction = 1.0f;
	shape_def.base_material.restitution = 0.0f;
	shape_def.filter.category_bits = solid::PROP;
	shape_def.filter.mask_bits = sees;
	physics::create_hull_shape(body, &shape_def, &box.base);
	return body;
}

// The refusal of `sim::create` for `tuning` and `course`, which it must give; nothing is left built.
fn String refusal_of(tuning::Tuning* tuning, course::Course* course)
{
	sim::Sim refused;
	content::Refusal refusal;
	assert(!sim::create(tuning, course, pinned_car::source(), &refused, &refusal), "the simulation was built, and a refusal was expected");
	assert(refusal.message().len > 0, "the simulation was refused without a reason");
	return refusal.message().copy(tmem);
}
